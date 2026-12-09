import 'dart:async';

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
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final AppDatabase db;
  final EdgeClient api;
  final ConnectivityService connectivity;
  final DateTime Function() _clock;

  final _statusController = StreamController<SyncStatus>.broadcast();
  SyncStatus _lastStatus = SyncStatus.idle;
  bool _disposed = false;

  Stream<SyncStatus> get status => _statusController.stream;
  SyncStatus get lastStatus => _lastStatus;

  Future<void> sync() async {
    try {
      await pushPending();
      await pushEdits();
      await pullChanges();
      await pullReferenceData();
    } catch (error) {
      if (kDebugMode) debugPrint('sync failed: $error');
      _emit(SyncStatus.error);
    }
  }

  Future<void> pushPending() async {
    if (!await _isOnline()) return;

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
        await db.categoryDao.upsertAll(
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
        await db.walletDao.upsertAll(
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
    );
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
