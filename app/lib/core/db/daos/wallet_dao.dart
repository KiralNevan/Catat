import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/wallets.dart';

part 'wallet_dao.g.dart';

@DriftAccessor(tables: [Wallets])
class WalletDao extends DatabaseAccessor<AppDatabase> with _$WalletDaoMixin {
  WalletDao(super.db);

  Stream<List<Wallet>> watchAll() {
    final query = select(wallets)
      ..where((w) => w.deletedAt.isNull())
      ..orderBy([(w) => OrderingTerm.asc(w.name)]);
    return query.watch();
  }

  Future<List<Wallet>> all() {
    return (select(wallets)..where((w) => w.deletedAt.isNull())).get();
  }

  Future<Wallet?> defaultWallet() {
    return (select(wallets)
          ..where((w) => w.isDefault.equals(true) & w.deletedAt.isNull()))
        .getSingleOrNull();
  }

  Future<void> upsertAll(List<WalletsCompanion> rows) {
    return batch((batch) {
      for (final row in rows) {
        batch.insert(
          wallets,
          row,
          onConflict: DoUpdate((_) => row, target: [wallets.id]),
        );
      }
    });
  }
}
