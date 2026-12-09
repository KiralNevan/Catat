import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/analytics/analytics.dart';
import '../../core/db/app_database.dart';
import '../../core/db/daos/wallet_dao.dart';
import '../../core/sync/sync_engine.dart';
import '../../core/sync/sync_providers.dart';

class WalletController {
  WalletController({
    required this.db,
    required this.sync,
    required this.uuid,
    required this.clock,
    required this.analytics,
  });

  final AppDatabase db;
  final SyncEngine sync;
  final Uuid uuid;
  final DateTime Function() clock;
  final Analytics analytics;

  Future<void> add(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.length > 40) {
      throw const FormatException('Nama dompet harus 1–40 karakter.');
    }
    final now = clock();
    final hasDefault = (await db.walletDao.defaultWallet()) != null;
    final id = uuid.v4();
    await db.walletDao.insertWallet(
      WalletsCompanion.insert(
        id: id,
        name: trimmed,
        isDefault: Value(!hasDefault),
        createdAt: now,
        updatedAt: now,
        syncStatus: const Value('pending'),
      ),
    );
    await analytics.capture(
      'wallet_changed',
      properties: const {'action': 'add'},
    );
    unawaited(sync.pushWalletEdits());
  }

  Future<void> rename(String id, String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.length > 40) {
      throw const FormatException('Nama dompet harus 1–40 karakter.');
    }
    await db.walletDao.rename(id, trimmed, clock());
    await analytics.capture(
      'wallet_changed',
      properties: const {'action': 'rename'},
    );
    unawaited(sync.pushWalletEdits());
  }

  Future<void> setOpeningBalance(String id, int amount) async {
    await db.walletDao.setOpeningBalance(id, amount, clock());
    await analytics.capture(
      'wallet_changed',
      properties: const {'action': 'opening_balance'},
    );
    unawaited(sync.pushWalletEdits());
  }

  Future<void> setDefault(String id) async {
    await db.walletDao.setDefault(id, clock());
    await analytics.capture(
      'wallet_changed',
      properties: const {'action': 'default'},
    );
    unawaited(sync.pushWalletEdits());
  }

  Future<void> delete(String id) async {
    await db.walletDao.softDelete(id, clock());
    await analytics.capture(
      'wallet_changed',
      properties: const {'action': 'delete'},
    );
    unawaited(sync.pushWalletEdits());
  }
}

final walletControllerProvider = Provider<WalletController>((ref) {
  return WalletController(
    db: ref.watch(databaseProvider),
    sync: ref.watch(syncEngineProvider),
    uuid: ref.watch(uuidProvider),
    clock: ref.watch(clockProvider),
    analytics: ref.watch(analyticsProvider),
  );
});

final walletBalancesProvider = StreamProvider<List<WalletBalance>>((ref) {
  return ref.watch(databaseProvider).walletDao.watchBalances();
});
