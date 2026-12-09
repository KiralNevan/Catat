import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/categories.dart';
import '../tables/transactions.dart';

part 'transaction_dao.g.dart';

@DriftAccessor(tables: [Transactions, Categories])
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

  Future<List<Transaction>> recent({int limit = 50}) {
    final query = select(transactions)
      ..where((t) => t.deletedAt.isNull())
      ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)])
      ..limit(limit);
    return query.get();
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
      variables: [
        Variable.withDateTime(from),
        Variable.withDateTime(to),
      ],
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
    return (update(transactions)..where((t) => t.clientId.equals(clientId))).write(
      TransactionsCompanion(
        status: Value(status),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> softDelete(String id, DateTime now) {
    return (update(transactions)..where((t) => t.id.equals(id))).write(
      TransactionsCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncStatus: const Value('pending'),
      ),
    );
  }

  Future<void> upsertServerRows(List<TransactionsCompanion> rows) {
    return batch((batch) {
      for (final row in rows) {
        batch.insert(
          transactions,
          row,
          onConflict: DoUpdate(
            (_) => row,
            target: [transactions.id],
          ),
        );
      }
    });
  }

  Future<void> replacePendingWithItems(
    String clientId,
    List<TransactionsCompanion> items,
  ) async {
    await transaction(() async {
      await (delete(transactions)..where((t) => t.clientId.equals(clientId))).go();
      if (items.isNotEmpty) {
        await batch((batch) {
          batch.insertAll(transactions, items);
        });
      }
    });
  }

  Future<int> count() async {
    final query = selectOnly(transactions)..addColumns([transactions.id.count()]);
    final row = await query.getSingle();
    return row.read(transactions.id.count()) ?? 0;
  }
}
