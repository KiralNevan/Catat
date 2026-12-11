import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/categories.dart';
import '../tables/transactions.dart';
import '../tables/wallets.dart';

part 'transaction_dao.g.dart';

class TransactionWithRefs {
  const TransactionWithRefs({
    required this.transaction,
    this.categoryName,
    this.walletName,
  });

  final Transaction transaction;
  final String? categoryName;
  final String? walletName;
}

@DriftAccessor(tables: [Transactions, Categories, Wallets])
class TransactionDao extends DatabaseAccessor<AppDatabase>
    with _$TransactionDaoMixin {
  TransactionDao(super.db);

  Future<void> insertTransaction(TransactionsCompanion entry) {
    return into(transactions).insert(entry);
  }

  Future<void> insertAll(List<TransactionsCompanion> entries) {
    return batch((batch) {
      batch.insertAll(transactions, entries);
    });
  }

  Future<List<Transaction>> inRange(DateTime start, DateTime end) {
    final query = select(transactions)
      ..where(
        (t) =>
            t.deletedAt.isNull() &
            t.occurredAt.isBiggerOrEqualValue(start) &
            t.occurredAt.isSmallerThanValue(end),
      )
      ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)]);
    return query.get();
  }

  Future<List<Transaction>> recent({int limit = 50}) {
    final query = select(transactions)
      ..where((t) => t.deletedAt.isNull())
      ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)])
      ..limit(limit);
    return query.get();
  }

  /// Riwayat untuk tab Catat: terbaru dulu, lengkap dengan nama kategori
  /// dan dompet untuk ditampilkan di kartu.
  Stream<List<TransactionWithRefs>> watchHistory({int limit = 500}) {
    final query =
        select(transactions).join([
            leftOuterJoin(
              categories,
              categories.id.equalsExp(transactions.categoryId),
            ),
            leftOuterJoin(wallets, wallets.id.equalsExp(transactions.walletId)),
          ])
          ..where(transactions.deletedAt.isNull())
          ..orderBy([
            OrderingTerm.desc(transactions.occurredAt),
            OrderingTerm.desc(transactions.createdAt),
          ])
          ..limit(limit);

    return query.watch().map(
      (rows) => rows
          .map(
            (row) => TransactionWithRefs(
              transaction: row.readTable(transactions),
              categoryName: row.readTableOrNull(categories)?.name,
              walletName: row.readTableOrNull(wallets)?.name,
            ),
          )
          .toList(),
    );
  }

  Stream<List<Transaction>> watchByDay(DateTime day) {
    final start = DateTime(day.year, day.month, day.day);
    final end = start.add(const Duration(days: 1));
    final query = select(transactions)
      ..where(
        (t) =>
            t.deletedAt.isNull() &
            t.occurredAt.isBiggerOrEqualValue(start) &
            t.occurredAt.isSmallerThanValue(end),
      )
      ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)]);
    return query.watch();
  }

  Future<Map<String, int>> sumByCategory(DateTime from, DateTime to) async {
    final rows = await customSelect(
      '''
      SELECT COALESCE(c.name, 'Tanpa kategori') AS category, SUM(t.amount) AS total
      FROM transactions t
      LEFT JOIN categories c ON c.id = t.category_id
      WHERE t.deleted_at IS NULL
        AND t.occurred_at >= ?
        AND t.occurred_at < ?
      GROUP BY COALESCE(c.name, 'Tanpa kategori')
      ORDER BY total DESC
      ''',
      variables: [Variable.withDateTime(from), Variable.withDateTime(to)],
      readsFrom: {transactions, categories},
    ).get();

    return {
      for (final row in rows)
        row.read<String>('category'): row.read<int>('total'),
    };
  }

  Future<void> markStatusByClientId(
    String clientId,
    String status,
    DateTime now,
  ) {
    return (update(
      transactions,
    )..where((t) => t.clientId.equals(clientId))).write(
      TransactionsCompanion(status: Value(status), updatedAt: Value(now)),
    );
  }

  Future<void> softDelete(String id, DateTime now) {
    return softDeleteMany([id], now);
  }

  Future<void> softDeleteMany(List<String> ids, DateTime now) {
    if (ids.isEmpty) return Future.value();
    return (update(transactions)..where((t) => t.id.isIn(ids))).write(
      TransactionsCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncStatus: const Value('pending'),
      ),
    );
  }

  Future<List<String>> idsByClientId(String clientId) async {
    final query = selectOnly(transactions)
      ..addColumns([transactions.id])
      ..where(
        transactions.clientId.equals(clientId) &
            transactions.deletedAt.isNull(),
      );
    final rows = await query.get();
    return rows.map((row) => row.read(transactions.id)!).toList();
  }

  Future<List<Transaction>> rowsByClientId(String clientId) {
    return (select(
      transactions,
    )..where((t) => t.clientId.equals(clientId) & t.deletedAt.isNull())).get();
  }

  Future<Transaction?> byId(String id) {
    return (select(
      transactions,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<void> updateCategory(String id, String categoryId, DateTime now) {
    return (update(transactions)..where((t) => t.id.equals(id))).write(
      TransactionsCompanion(
        categoryId: Value(categoryId),
        status: const Value('confirmed'),
        updatedAt: Value(now),
        syncStatus: const Value('pending'),
      ),
    );
  }

  Future<void> saveEdit({
    required String id,
    required int amount,
    required String? categoryId,
    required String? walletId,
    required DateTime occurredAt,
    required String? note,
    required DateTime now,
    String? kind,
  }) {
    return (update(transactions)..where((t) => t.id.equals(id))).write(
      TransactionsCompanion(
        amount: Value(amount),
        kind: kind == null ? const Value.absent() : Value(kind),
        categoryId: Value(categoryId),
        walletId: Value(walletId),
        occurredAt: Value(occurredAt),
        note: Value(note),
        status: const Value('confirmed'),
        updatedAt: Value(now),
        syncStatus: const Value('pending'),
      ),
    );
  }

  /// Baris lokal yang perlu dikirim ke server: hasil edit atau soft delete.
  /// Kartu optimistis yang belum diparse tetap berstatus `pending`, jadi
  /// tidak ikut dikirim sebagai edit.
  Future<List<Transaction>> pendingEdits() {
    final query = select(transactions)
      ..where(
        (t) =>
            t.syncStatus.equals('pending') & t.status.equals('pending').not(),
      )
      ..orderBy([(t) => OrderingTerm.asc(t.updatedAt)]);
    return query.get();
  }

  Future<void> markSynced(List<String> ids) {
    if (ids.isEmpty) return Future.value();
    return (update(transactions)..where((t) => t.id.isIn(ids))).write(
      const TransactionsCompanion(syncStatus: Value('synced')),
    );
  }

  /// Undo: hidupkan lagi baris yang mungkin sudah terhapus permanen oleh pull.
  Future<void> restoreRows(List<Transaction> originals, DateTime now) async {
    await transaction(() async {
      for (final original in originals) {
        final existing = await byId(original.id);
        if (existing == null) {
          await into(transactions).insert(
            original
                .toCompanion(false)
                .copyWith(
                  deletedAt: const Value(null),
                  updatedAt: Value(now),
                  syncStatus: const Value('pending'),
                ),
          );
        } else {
          await (update(
            transactions,
          )..where((t) => t.id.equals(original.id))).write(
            TransactionsCompanion(
              deletedAt: const Value(null),
              updatedAt: Value(now),
              syncStatus: const Value('pending'),
            ),
          );
        }
      }
    });
  }

  /// Terapkan baris server dengan aturan last-write-wins. Baris lokal yang
  /// masih pending dan lebih baru tidak boleh ditimpa.
  Future<void> applyServerRows(List<TransactionsCompanion> rows) async {
    await transaction(() async {
      for (final row in rows) {
        final id = row.id.value;
        final clientId = row.clientId.value;
        final itemIndex = row.itemIndex.present ? row.itemIndex.value : 0;
        final serverUpdated = row.updatedAt.value;
        final serverDeleted = row.deletedAt.present
            ? row.deletedAt.value
            : null;

        final existing = await byId(id);
        if (existing == null) {
          final placeholder =
              await (select(transactions)..where(
                    (t) =>
                        t.clientId.equals(clientId) &
                        t.itemIndex.equals(itemIndex),
                  ))
                  .getSingleOrNull();
          if (placeholder != null) {
            if (placeholder.syncStatus == 'pending' &&
                placeholder.updatedAt.isAfter(serverUpdated)) {
              continue;
            }
            await (delete(
              transactions,
            )..where((t) => t.id.equals(placeholder.id))).go();
          }
          if (serverDeleted == null) {
            await into(transactions).insert(row);
          }
          continue;
        }

        if (existing.syncStatus == 'pending' &&
            existing.updatedAt.isAfter(serverUpdated)) {
          continue;
        }

        if (serverDeleted != null) {
          await (delete(transactions)..where((t) => t.id.equals(id))).go();
          continue;
        }

        await (update(transactions)..where((t) => t.id.equals(id))).write(row);
      }
    });
  }

  Future<void> upsertServerRows(List<TransactionsCompanion> rows) {
    return applyServerRows(rows);
  }

  /// Ganti kartu optimistis dengan hasil server. Kalau pengguna sempat
  /// mengedit kartu sebelum antrean terkirim, edit itu dipertahankan.
  Future<void> replacePendingWithItems(
    String clientId,
    List<TransactionsCompanion> items,
  ) async {
    await transaction(() async {
      final localRows = await rowsByClientId(clientId);
      final edited = <int, Transaction>{
        for (final row in localRows)
          if (row.updatedAt.isAfter(row.createdAt)) row.itemIndex: row,
      };

      await (delete(
        transactions,
      )..where((t) => t.clientId.equals(clientId))).go();
      if (items.isEmpty) return;

      final merged = <TransactionsCompanion>[];
      for (final item in items) {
        final index = item.itemIndex.present ? item.itemIndex.value : 0;
        final local = edited[index];
        if (local == null) {
          merged.add(item);
          continue;
        }
        merged.add(
          item.copyWith(
            amount: Value(local.amount),
            categoryId: Value(local.categoryId),
            walletId: Value(local.walletId),
            note: Value(local.note),
            occurredAt: Value(local.occurredAt),
            status: const Value('confirmed'),
            deletedAt: Value(local.deletedAt),
            updatedAt: Value(local.updatedAt),
            syncStatus: const Value('pending'),
          ),
        );
      }

      await batch((batch) {
        batch.insertAll(transactions, merged);
      });
    });
  }

  Future<int> count() async {
    final query = selectOnly(transactions)
      ..addColumns([transactions.id.count()]);
    final row = await query.getSingle();
    return row.read(transactions.id.count()) ?? 0;
  }
}
