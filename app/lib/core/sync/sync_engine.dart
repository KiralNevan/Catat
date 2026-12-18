import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../db/app_database.dart';
import 'connectivity_service.dart';
import 'edge_client.dart';
import 'sync_models.dart';

enum SyncStatus { idle, syncing, offline, error }

class SyncEngine {
  SyncEngine({
    required this.db,
    required this.api,
    required this.connectivity,
    this.canUseLlm,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final AppDatabase db;
  final EdgeClient api;
  final ConnectivityService connectivity;

  /// Kalau diisi dan mengembalikan false, antrean tidak dikirim ke Edge
  /// supaya teks tidak pernah sampai ke penyedia LLM tanpa persetujuan.
  final Future<bool> Function()? canUseLlm;
  final DateTime Function() _clock;

  final _statusController = StreamController<SyncStatus>.broadcast();
  SyncStatus _lastStatus = SyncStatus.idle;
  bool _disposed = false;

  Stream<SyncStatus> get status => _statusController.stream;
  SyncStatus get lastStatus => _lastStatus;

  Future<void>? _syncInFlight;

  Future<void> sync() {
    final running = _syncInFlight;
    if (running != null) return running;
    final future = _sync().whenComplete(() => _syncInFlight = null);
    _syncInFlight = future;
    return future;
  }

  Future<void> _sync() async {
    try {
      await pushMerchantRules();
      await pushWalletRules();
      await pushPending();
      await pushEdits();
      await pushCategoryEdits();
      await pushWalletEdits();
      await pushWalletTransfers();
      await pullChanges();
      await pullWalletTransfers();
      await pullReferenceData();
      await pullMerchantRules();
      await pullWalletRules();
    } catch (error) {
      if (kDebugMode) debugPrint('sync failed: $error');
      _emit(SyncStatus.error);
    }
  }

  Future<void> pushPending() async {
    if (!await _isOnline()) return;
    if (canUseLlm != null && !await canUseLlm!()) {
      _emit(SyncStatus.idle);
      return;
    }

    // Pastikan rule hasil belajar sudah ada di server sebelum teks diparse.
    await pushWalletRules();
    await pushMerchantRules();

    _emit(SyncStatus.syncing);
    var failed = false;
    final pending = await db.pendingCaptureDao.listReady(_clock());

    for (final capture in pending) {
      try {
        final result = await api.parseTransaction(
          clientId: capture.clientId,
          text: capture.content,
          now: _clock(),
          source: capture.source,
        );
        await db.transactionDao.replacePendingWithItems(
          capture.clientId,
          result.items.map(_toCompanion).toList(),
        );
        await db.pendingCaptureDao.deleteCapture(capture.clientId);
      } catch (error) {
        failed = true;
        if (kDebugMode) {
          debugPrint('pushPending failed: $error');
        }
        final attempts = await db.pendingCaptureDao.markAttempt(
          capture.clientId,
          error.toString(),
          _clock(),
        );
        if (attempts >= 5) {
          await db.transactionDao.markStatusByClientId(
            capture.clientId,
            'failed',
            _clock(),
          );
        }
      }
    }

    _emit(failed ? SyncStatus.error : SyncStatus.idle);
  }

  /// Saat persetujuan AI dicabut: jangan pernah kirim teks yang masih
  /// mengantre. Baris lokal ditandai perlu dicek dan tetap di HP.
  Future<void> releaseUnsyncedCaptures() async {
    final pending = await db.pendingCaptureDao.all();
    if (pending.isEmpty) return;
    final now = _clock();
    for (final capture in pending) {
      await db.transactionDao.markStatusByClientId(
        capture.clientId,
        'needs_review',
        now,
      );
      await db.pendingCaptureDao.deleteCapture(capture.clientId);
    }
  }

  /// Kirim hasil edit dan soft delete lokal lewat PostgREST.
  Future<void> pushEdits() async {
    if (!await _isOnline()) return;

    _emit(SyncStatus.syncing);
    try {
      final pendingCaptures = await db.pendingCaptureDao.all();
      final pendingIds = pendingCaptures.map((row) => row.clientId).toSet();
      final rows = (await db.transactionDao.pendingEdits())
          .where((row) => !pendingIds.contains(row.clientId))
          .toList();
      if (rows.isNotEmpty) {
        final pushed = await api.pushTransactionEdits(
          rows.map(_toRemote).toList(),
        );
        await db.transactionDao.markSynced(pushed.toList());
      }
      _emit(SyncStatus.idle);
    } catch (error) {
      if (kDebugMode) debugPrint('pushEdits failed: $error');
      _emit(SyncStatus.error);
    }
  }

  Future<void> pullChanges() async {
    if (!await _isOnline()) return;

    _emit(SyncStatus.syncing);
    try {
      var since =
          await db.syncMetaDao.lastPulledAt() ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);

      while (true) {
        final rows = await api.pullTransactions(since);
        if (rows.isEmpty) break;

        await db.transactionDao.applyServerRows(
          rows.map(_toCompanion).toList(),
        );

        final latest = rows
            .map((row) => row.updatedAt)
            .reduce((a, b) => a.isAfter(b) ? a : b);
        if (!latest.isAfter(since)) break;
        await db.syncMetaDao.setLastPulledAt(latest);
        since = latest;

        if (rows.length < 500) break;
      }
      _emit(SyncStatus.idle);
    } catch (error) {
      if (kDebugMode) debugPrint('pullChanges failed: $error');
      _emit(SyncStatus.error);
    }
  }

  Future<void> pullReferenceData() async {
    if (!await _isOnline()) return;

    try {
      final data = await api.pullReferenceData();
      if (data.categories.isNotEmpty) {
        await db.categoryDao.applyServerRows(
          data.categories
              .map(
                (item) => CategoriesCompanion.insert(
                  id: item.id,
                  userId: Value(item.userId),
                  name: item.name,
                  kind: Value(item.kind),
                  sortOrder: Value(item.sortOrder),
                  createdAt: item.createdAt,
                  updatedAt: item.updatedAt,
                  deletedAt: Value(item.deletedAt),
                  syncStatus: const Value('synced'),
                ),
              )
              .toList(),
        );
      }
      if (data.wallets.isNotEmpty) {
        await db.walletDao.applyServerRows(
          data.wallets
              .map(
                (item) => WalletsCompanion.insert(
                  id: item.id,
                  userId: const Value(null),
                  name: item.name,
                  openingBalance: Value(item.openingBalance),
                  isDefault: Value(item.isDefault),
                  createdAt: item.createdAt,
                  updatedAt: item.updatedAt,
                  deletedAt: Value(item.deletedAt),
                  syncStatus: const Value('synced'),
                ),
              )
              .toList(),
        );
      }
    } catch (error) {
      if (kDebugMode) debugPrint('pullReferenceData failed: $error');
      _emit(SyncStatus.error);
    }
  }

  Future<void> pushMerchantRules() async {
    if (!await _isOnline()) return;

    _emit(SyncStatus.syncing);
    try {
      final rules = await db.merchantRuleDao.pending();
      if (rules.isNotEmpty) {
        await api.pushMerchantRules(
          rules
              .map(
                (rule) => RemoteMerchantRule(
                  pattern: rule.pattern,
                  categoryId: rule.categoryId,
                ),
              )
              .toList(),
        );
        await db.merchantRuleDao.markSynced(
          rules.map((rule) => rule.pattern).toList(),
        );
      }
      _emit(SyncStatus.idle);
    } catch (error) {
      if (kDebugMode) debugPrint('pushMerchantRules failed: $error');
      _emit(SyncStatus.error);
    }
  }

  Future<void> pullMerchantRules() async {
    if (!await _isOnline()) return;

    try {
      final rules = await api.pullMerchantRules();
      if (rules.isEmpty) return;
      final now = _clock();
      await db.merchantRuleDao.applyServerRules(
        rules
            .map(
              (rule) => MerchantRulesCompanion.insert(
                pattern: rule.pattern,
                categoryId: rule.categoryId,
                createdAt: now,
                updatedAt: now,
                syncStatus: const Value('synced'),
              ),
            )
            .toList(),
      );
    } catch (error) {
      if (kDebugMode) debugPrint('pullMerchantRules failed: $error');
      _emit(SyncStatus.error);
    }
  }

  Future<void> pushWalletRules() async {
    if (!await _isOnline()) return;

    _emit(SyncStatus.syncing);
    try {
      final rules = await db.walletRuleDao.pending();
      if (rules.isNotEmpty) {
        await api.pushWalletRules(
          rules
              .map(
                (rule) => RemoteWalletRule(
                  pattern: rule.pattern,
                  walletId: rule.walletId,
                ),
              )
              .toList(),
        );
        await db.walletRuleDao.markSynced(
          rules.map((rule) => rule.pattern).toList(),
        );
      }
      _emit(SyncStatus.idle);
    } catch (error) {
      if (kDebugMode) debugPrint('pushWalletRules failed: $error');
      _emit(SyncStatus.error);
    }
  }

  Future<void> pullWalletRules() async {
    if (!await _isOnline()) return;

    try {
      final rules = await api.pullWalletRules();
      if (rules.isEmpty) return;
      final now = _clock();
      await db.walletRuleDao.applyServerRules(
        rules
            .map(
              (rule) => WalletRulesCompanion.insert(
                pattern: rule.pattern,
                walletId: rule.walletId,
                createdAt: now,
                updatedAt: now,
                syncStatus: const Value('synced'),
              ),
            )
            .toList(),
      );
    } catch (error) {
      if (kDebugMode) debugPrint('pullWalletRules failed: $error');
      _emit(SyncStatus.error);
    }
  }

  Future<void> pushCategoryEdits() async {
    if (!await _isOnline()) return;

    _emit(SyncStatus.syncing);
    try {
      final rows = await db.categoryDao.pending();
      if (rows.isNotEmpty) {
        await api.pushCategoryEdits(
          rows
              .map(
                (row) => RemoteCategoryEdit(
                  id: row.id,
                  name: row.name,
                  kind: row.kind,
                  sortOrder: row.sortOrder,
                  deletedAt: row.deletedAt,
                ),
              )
              .toList(),
        );
        await db.categoryDao.markSynced(rows.map((row) => row.id).toList());
      }
      _emit(SyncStatus.idle);
    } catch (error) {
      if (kDebugMode) debugPrint('pushCategoryEdits failed: $error');
      _emit(SyncStatus.error);
    }
  }

  Future<void> pushWalletEdits() async {
    if (!await _isOnline()) return;

    _emit(SyncStatus.syncing);
    try {
      final rows = await db.walletDao.pending();
      if (rows.isNotEmpty) {
        await api.pushWalletEdits(
          rows
              .map(
                (row) => RemoteWalletEdit(
                  id: row.id,
                  name: row.name,
                  openingBalance: row.openingBalance,
                  isDefault: row.isDefault,
                  deletedAt: row.deletedAt,
                ),
              )
              .toList(),
        );
        await db.walletDao.markSynced(rows.map((row) => row.id).toList());
      }
      _emit(SyncStatus.idle);
    } catch (error) {
      if (kDebugMode) debugPrint('pushWalletEdits failed: $error');
      _emit(SyncStatus.error);
    }
  }

  Future<void> pushWalletTransfers() async {
    if (!await _isOnline()) return;

    _emit(SyncStatus.syncing);
    try {
      final rows = await db.walletTransferDao.pending();
      if (rows.isNotEmpty) {
        final pushed = await api.pushWalletTransfers(
          rows
              .map(
                (row) => RemoteWalletTransfer(
                  id: row.id,
                  fromWalletId: row.fromWalletId,
                  toWalletId: row.toWalletId,
                  amount: row.amount,
                  note: row.note,
                  occurredAt: row.occurredAt,
                  createdAt: row.createdAt,
                  updatedAt: row.updatedAt,
                  deletedAt: row.deletedAt,
                ),
              )
              .toList(),
        );
        await db.walletTransferDao.markSynced(pushed.toList());
      }
      _emit(SyncStatus.idle);
    } catch (error) {
      if (kDebugMode) debugPrint('pushWalletTransfers failed: $error');
      _emit(SyncStatus.error);
    }
  }

  Future<void> pullWalletTransfers() async {
    if (!await _isOnline()) return;

    try {
      final rows = await api.pullWalletTransfers();
      if (rows.isNotEmpty) {
        await db.walletTransferDao.applyServerRows(
          rows
              .map(
                (row) => WalletTransfersCompanion.insert(
                  id: row.id,
                  fromWalletId: row.fromWalletId,
                  toWalletId: row.toWalletId,
                  amount: row.amount,
                  note: Value(row.note),
                  occurredAt: row.occurredAt,
                  createdAt: row.createdAt,
                  updatedAt: row.updatedAt,
                  deletedAt: Value(row.deletedAt),
                  syncStatus: const Value('synced'),
                ),
              )
              .toList(),
        );
      }
    } catch (error) {
      if (kDebugMode) debugPrint('pullWalletTransfers failed: $error');
      _emit(SyncStatus.error);
    }
  }

  Future<bool> _isOnline() async {
    try {
      final online = await connectivity.isOnline();
      if (!online) _emit(SyncStatus.offline);
      return online;
    } catch (_) {
      return false;
    }
  }

  RemoteTransaction _toRemote(Transaction row) {
    return RemoteTransaction(
      id: row.id,
      clientId: row.clientId,
      itemIndex: row.itemIndex,
      kind: row.kind,
      amount: row.amount,
      walletId: row.walletId,
      categoryId: row.categoryId,
      note: row.note,
      rawText: row.rawText,
      occurredAt: row.occurredAt,
      status: row.status,
      source: row.source,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      deletedAt: row.deletedAt,
      categoryCandidates: _parseCandidates(row.categoryCandidates),
    );
  }

  List<CategoryCandidate> _parseCandidates(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map(
            (item) =>
                CategoryCandidate.fromMap(Map<String, dynamic>.from(item)),
          )
          .where((item) => item.id.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  TransactionsCompanion _toCompanion(RemoteTransaction row) {
    return TransactionsCompanion(
      id: Value(row.id),
      clientId: Value(row.clientId),
      itemIndex: Value(row.itemIndex),
      walletId: Value(row.walletId),
      categoryId: Value(row.categoryId),
      kind: Value(row.kind),
      amount: Value(row.amount),
      note: Value(row.note),
      rawText: Value(row.rawText),
      occurredAt: Value(row.occurredAt),
      status: Value(row.status),
      source: Value(row.source),
      createdAt: Value(row.createdAt),
      updatedAt: Value(row.updatedAt),
      deletedAt: Value(row.deletedAt),
      categoryCandidates: row.categoryCandidates.isEmpty
          ? const Value.absent()
          : Value(
              jsonEncode(
                row.categoryCandidates.map((item) => item.toMap()).toList(),
              ),
            ),
      syncStatus: const Value('synced'),
    );
  }

  void _emit(SyncStatus status) {
    _lastStatus = status;
    if (!_disposed) _statusController.add(status);
  }

  Future<void> dispose() async {
    _disposed = true;
    await _statusController.close();
  }
}
