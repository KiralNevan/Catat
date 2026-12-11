import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/transactions.dart';
import '../tables/wallet_transfers.dart';
import '../tables/wallets.dart';

part 'wallet_dao.g.dart';

class WalletBalance {
  const WalletBalance({
    required this.id,
    required this.name,
    required this.openingBalance,
    required this.isDefault,
    required this.balance,
  });

  final String id;
  final String name;
  final int openingBalance;
  final bool isDefault;
  final int balance;
}

@DriftAccessor(tables: [Wallets, Transactions, WalletTransfers])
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

  Future<void> insertWallet(WalletsCompanion entry) {
    return into(wallets).insert(entry);
  }

  Future<Wallet?> defaultWallet() {
    // Data lama/edge case bisa punya lebih dari satu default. Ambil satu
    // secara deterministik daripada melempar "Too many elements".
    return (select(wallets)
          ..where((w) => w.isDefault.equals(true) & w.deletedAt.isNull())
          ..orderBy([(w) => OrderingTerm.asc(w.name)])
          ..limit(1))
        .getSingleOrNull();
  }

  Stream<List<WalletBalance>> watchBalances() {
    return customSelect(
      '''
      SELECT w.id, w.name, w.opening_balance, w.is_default,
        w.opening_balance
        + COALESCE((
            SELECT SUM(
              CASE WHEN t.kind = 'income' THEN t.amount
                   WHEN t.kind = 'expense' THEN -t.amount
                   ELSE 0 END
            )
            FROM transactions t
            WHERE t.wallet_id = w.id AND t.deleted_at IS NULL
          ), 0)
        + COALESCE((
            SELECT SUM(wt.amount)
            FROM wallet_transfers wt
            WHERE wt.to_wallet_id = w.id AND wt.deleted_at IS NULL
          ), 0)
        - COALESCE((
            SELECT SUM(wt.amount)
            FROM wallet_transfers wt
            WHERE wt.from_wallet_id = w.id AND wt.deleted_at IS NULL
          ), 0) AS balance
      FROM wallets w
      WHERE w.deleted_at IS NULL
      ORDER BY w.name
      ''',
      readsFrom: {wallets, transactions, walletTransfers},
    ).watch().map(
      (rows) => rows
          .map(
            (row) => WalletBalance(
              id: row.read<String>('id'),
              name: row.read<String>('name'),
              openingBalance: row.read<int>('opening_balance'),
              isDefault: row.read<int>('is_default') == 1,
              balance: row.read<int>('balance'),
            ),
          )
          .toList(),
    );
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

  Future<void> applyServerRows(List<WalletsCompanion> rows) async {
    await transaction(() async {
      for (final row in rows) {
        final existing = await (select(
          wallets,
        )..where((w) => w.id.equals(row.id.value))).getSingleOrNull();
        if (existing != null && existing.syncStatus == 'pending') continue;
        await into(
          wallets,
        ).insert(row, onConflict: DoUpdate((_) => row, target: [wallets.id]));
      }
    });
  }

  Future<void> rename(String id, String name, DateTime now) {
    return (update(wallets)..where((w) => w.id.equals(id))).write(
      WalletsCompanion(
        name: Value(name),
        updatedAt: Value(now),
        syncStatus: const Value('pending'),
      ),
    );
  }

  Future<void> setOpeningBalance(String id, int amount, DateTime now) {
    return (update(wallets)..where((w) => w.id.equals(id))).write(
      WalletsCompanion(
        openingBalance: Value(amount),
        updatedAt: Value(now),
        syncStatus: const Value('pending'),
      ),
    );
  }

  Future<void> setDefault(String id, DateTime now) async {
    await transaction(() async {
      await update(wallets).write(
        WalletsCompanion(
          isDefault: const Value(false),
          updatedAt: Value(now),
          syncStatus: const Value('pending'),
        ),
      );
      await (update(wallets)..where((w) => w.id.equals(id))).write(
        WalletsCompanion(
          isDefault: const Value(true),
          updatedAt: Value(now),
          syncStatus: const Value('pending'),
        ),
      );
    });
  }

  Future<void> softDelete(String id, DateTime now) async {
    await transaction(() async {
      final wallet = await (select(
        wallets,
      )..where((w) => w.id.equals(id))).getSingleOrNull();
      if (wallet == null) return;

      if (wallet.isDefault) {
        final replacement =
            await (select(wallets)
                  ..where((w) => w.id.equals(id).not() & w.deletedAt.isNull())
                  ..orderBy([(w) => OrderingTerm.asc(w.name)])
                  ..limit(1))
                .getSingleOrNull();
        if (replacement != null) {
          await (update(
            wallets,
          )..where((w) => w.id.equals(replacement.id))).write(
            WalletsCompanion(
              isDefault: const Value(true),
              updatedAt: Value(now),
              syncStatus: const Value('pending'),
            ),
          );
        }
      }

      await (update(wallets)..where((w) => w.id.equals(id))).write(
        WalletsCompanion(
          deletedAt: Value(now),
          isDefault: const Value(false),
          updatedAt: Value(now),
          syncStatus: const Value('pending'),
        ),
      );
    });
  }

  Future<List<Wallet>> pending() {
    return (select(
      wallets,
    )..where((w) => w.syncStatus.equals('pending'))).get();
  }

  Future<void> markSynced(List<String> ids) {
    if (ids.isEmpty) return Future.value();
    return (update(wallets)..where((w) => w.id.isIn(ids))).write(
      const WalletsCompanion(syncStatus: Value('synced')),
    );
  }
}
