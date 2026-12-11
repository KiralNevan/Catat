import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/analytics/analytics.dart';
import '../../core/db/app_database.dart';
import '../../core/sync/sync_engine.dart';
import '../../core/sync/sync_providers.dart';

class WalletTransferController {
  WalletTransferController({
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

  Future<void> add({
    required String fromWalletId,
    required String toWalletId,
    required int amount,
    String? note,
  }) async {
    if (fromWalletId == toWalletId) {
      throw const FormatException('Dompet asal dan tujuan harus berbeda.');
    }
    if (amount <= 0 || amount >= 100000000000) {
      throw const FormatException('Nominal harus lebih dari 0.');
    }
    final wallets = await db.walletDao.all();
    final ids = wallets.map((wallet) => wallet.id).toSet();
    if (!ids.contains(fromWalletId) || !ids.contains(toWalletId)) {
      throw const FormatException('Dompet tidak ditemukan.');
    }
    final trimmed = note?.trim() ?? '';
    if (trimmed.length > 120) {
      throw const FormatException('Catatan maksimal 120 karakter.');
    }

    final now = clock();
    await db.walletTransferDao.insertTransfer(
      WalletTransfersCompanion.insert(
        id: uuid.v4(),
        fromWalletId: fromWalletId,
        toWalletId: toWalletId,
        amount: amount,
        note: Value(trimmed.isEmpty ? null : trimmed),
        occurredAt: now,
        createdAt: now,
        updatedAt: now,
        syncStatus: const Value('pending'),
      ),
    );
    await analytics.capture('wallet_transferred');
    unawaited(sync.pushWalletTransfers());
  }
}

final walletTransfersProvider = StreamProvider<List<WalletTransfer>>((ref) {
  return ref.watch(databaseProvider).walletTransferDao.watchRecent(limit: 5);
});

final walletTransferControllerProvider = Provider<WalletTransferController>((
  ref,
) {
  return WalletTransferController(
    db: ref.watch(databaseProvider),
    sync: ref.watch(syncEngineProvider),
    uuid: ref.watch(uuidProvider),
    clock: ref.watch(clockProvider),
    analytics: ref.watch(analyticsProvider),
  );
});
