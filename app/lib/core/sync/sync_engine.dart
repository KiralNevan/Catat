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
    await pushPending();
    await pullChanges();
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

  Future<void> pullChanges() async {
    if (!await _isOnline()) return;

    _emit(SyncStatus.syncing);
    try {
      final since = await db.syncMetaDao.lastPulledAt() ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
      final rows = await api.pullTransactions(since);
      if (rows.isNotEmpty) {
        await db.transactionDao.upsertServerRows(
          rows.map(_toCompanion).toList(),
        );
        final latest = rows
            .map((row) => row.updatedAt)
            .reduce((a, b) => a.isAfter(b) ? a : b);
        await db.syncMetaDao.setLastPulledAt(latest);
      }
      _emit(SyncStatus.idle);
    } catch (_) {
      _emit(SyncStatus.error);
    }
  }

  Future<bool> _isOnline() async {
    final online = await connectivity.isOnline();
    if (!online) _emit(SyncStatus.offline);
    return online;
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
