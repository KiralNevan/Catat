import 'package:catat/core/db/app_database.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    final now = DateTime(2026, 12, 9, 12);
    await db.categoryDao.upsertAll([
      CategoriesCompanion.insert(
        id: 'cat-food',
        name: 'Makanan',
        createdAt: now,
        updatedAt: now,
      ),
      CategoriesCompanion.insert(
        id: 'cat-transport',
        name: 'Transportasi',
        createdAt: now,
        updatedAt: now,
      ),
    ]);
  });

  tearDown(() async {
    await db.close();
  });

  test('sumByCategory menghitung hanya transaksi non-deleted', () async {
    final now = DateTime(2026, 12, 9, 12);
    await db.transactionDao.insertAll([
      makeTx(
        id: 't1',
        clientId: 'c1',
        amount: 25000,
        categoryId: 'cat-food',
        occurredAt: now,
      ),
      makeTx(
        id: 't2',
        clientId: 'c2',
        amount: 18000,
        categoryId: 'cat-transport',
        occurredAt: now,
      ),
      makeTx(
        id: 't3',
        clientId: 'c3',
        amount: 999,
        categoryId: 'cat-food',
        occurredAt: now,
        deletedAt: now,
      ),
    ]);

    final result = await db.transactionDao.sumByCategory(
      DateTime(2026, 12, 1),
      DateTime(2027, 1, 1),
    );

    expect(result['Makanan'], 25000);
    expect(result['Transportasi'], 18000);
    expect(result.values.fold<int>(0, (a, b) => a + b), 43000);
  });

  test('softDelete menghapus transaksi dari agregat', () async {
    final now = DateTime(2026, 12, 9, 12);
    await db.transactionDao.insertTransaction(
      makeTx(
        id: 't1',
        clientId: 'c1',
        amount: 25000,
        categoryId: 'cat-food',
        occurredAt: now,
      ),
    );

    await db.transactionDao.softDelete('t1', now);
    final result = await db.transactionDao.sumByCategory(
      DateTime(2026, 12, 1),
      DateTime(2027, 1, 1),
    );

    expect(result, isEmpty);
  });

  test('pending capture retry memakai backoff dan gagal setelah 5 kali', () async {
    final now = DateTime(2026, 12, 9, 12);
    await db.pendingCaptureDao.insertCapture(
      PendingCapturesCompanion.insert(
        clientId: 'c1',
        content: 'makan 25rb',
        createdAt: now,
        nextAttemptAt: now,
      ),
    );

    expect(await db.pendingCaptureDao.listReady(now), hasLength(1));
    await db.pendingCaptureDao.markAttempt('c1', 'network', now);
    expect(await db.pendingCaptureDao.listReady(now), isEmpty);
    expect(
      await db.pendingCaptureDao.listReady(now.add(const Duration(seconds: 3))),
      hasLength(1),
    );

    for (var i = 0; i < 4; i++) {
      await db.pendingCaptureDao.markAttempt('c1', 'network', now);
    }
    final rows = await db.pendingCaptureDao.all();
    expect(rows.single.attempts, 5);
    expect(rows.single.status, 'failed');
  });

  test('sync meta menyimpan last pulled at', () async {
    final now = DateTime.utc(2026, 12, 9, 5);
    await db.syncMetaDao.setLastPulledAt(now);
    expect(await db.syncMetaDao.lastPulledAt(), now);
  });
}

TransactionsCompanion makeTx({
  required String id,
  required String clientId,
  required int amount,
  required String categoryId,
  required DateTime occurredAt,
  DateTime? deletedAt,
}) {
  final now = DateTime(2026, 12, 9, 12);
  return TransactionsCompanion.insert(
    id: id,
    clientId: clientId,
    amount: amount,
    categoryId: Value(categoryId),
    occurredAt: occurredAt,
    createdAt: now,
    updatedAt: now,
    deletedAt: Value(deletedAt),
    status: const Value('confirmed'),
    syncStatus: const Value('synced'),
  );
}
