import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/wallet_transfers.dart';

part 'wallet_transfer_dao.g.dart';

@DriftAccessor(tables: [WalletTransfers])
class WalletTransferDao extends DatabaseAccessor<AppDatabase>
    with _$WalletTransferDaoMixin {
  WalletTransferDao(super.db);

  Future<void> insertTransfer(WalletTransfersCompanion entry) {
    return into(walletTransfers).insert(entry);
  }

  Future<List<WalletTransfer>> pending() {
    return (select(
      walletTransfers,
    )..where((t) => t.syncStatus.equals('pending'))).get();
  }

  Future<void> markSynced(List<String> ids) {
    if (ids.isEmpty) return Future.value();
    return (update(walletTransfers)..where((t) => t.id.isIn(ids))).write(
      const WalletTransfersCompanion(syncStatus: Value('synced')),
    );
  }

  Future<void> applyServerRows(List<WalletTransfersCompanion> rows) async {
    await transaction(() async {
      for (final row in rows) {
        final existing = await (select(
          walletTransfers,
        )..where((t) => t.id.equals(row.id.value))).getSingleOrNull();
        if (existing != null && existing.syncStatus == 'pending') continue;
        await into(walletTransfers).insert(
          row,
          onConflict: DoUpdate((_) => row, target: [walletTransfers.id]),
        );
      }
    });
  }

  Stream<List<WalletTransfer>> watchRecent({int limit = 20}) {
    return (select(walletTransfers)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)])
          ..limit(limit))
        .watch();
  }
}
