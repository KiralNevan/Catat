import 'package:catat/core/db/app_database.dart';
import 'package:catat/features/summary/summary_queries.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/timezone.dart' as tz;

void main() {
  late AppDatabase db;
  late tz.Location location;

  setUpAll(() {
    initializeSummaryTimezones();
    location = tz.getLocation('Asia/Jakarta');
  });

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await db.categoryDao.upsertAll([
      CategoriesCompanion.insert(
        id: 'cat-makan',
        name: 'Makanan',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      ),
      CategoriesCompanion.insert(
        id: 'cat-trans',
        name: 'Transportasi',
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      ),
      CategoriesCompanion.insert(
        id: 'cat-gaji',
        name: 'Gaji',
        kind: const Value('income'),
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      ),
    ]);
  });

  tearDown(() async {
    await db.close();
  });

  DateTime wib(int year, int month, int day, [int hour = 12, int minute = 0]) {
    return tz.TZDateTime(location, year, month, day, hour, minute).toUtc();
  }

  Future<void> insert({
    required String id,
    required int amount,
    required DateTime occurredAt,
    String kind = 'expense',
    String? categoryId,
    String? note,
  }) {
    return db.transactionDao.insertTransaction(
      TransactionsCompanion.insert(
        id: id,
        clientId: 'client-$id',
        amount: amount,
        kind: Value(kind),
        categoryId: Value(categoryId),
        note: Value(note),
        occurredAt: occurredAt,
        createdAt: occurredAt,
        updatedAt: occurredAt,
        status: const Value('confirmed'),
        syncStatus: const Value('synced'),
      ),
    );
  }

  test(
    'ringkasan bulan menghitung pemasukan, pengeluaran, kategori, top 5',
    () async {
      await insert(
        id: 't1',
        amount: 25000,
        categoryId: 'cat-makan',
        note: 'makan siang',
        occurredAt: wib(2026, 12, 5),
      );
      await insert(
        id: 't2',
        amount: 18000,
        categoryId: 'cat-trans',
        note: 'ojol',
        occurredAt: wib(2026, 12, 6),
      );
      await insert(
        id: 't3',
        amount: 100000,
        kind: 'income',
        categoryId: 'cat-gaji',
        note: 'gaji',
        occurredAt: wib(2026, 12, 7),
      );
      await insert(id: 'outside', amount: 5000, occurredAt: wib(2027, 1, 2));

      final summary = await loadSummary(
        db,
        DateTime(2026, 12, 1),
        timezone: 'Asia/Jakarta',
      );

      expect(summary.income, 100000);
      expect(summary.expense, 43000);
      expect(summary.balance, 57000);
      expect(summary.byCategory, hasLength(2));
      expect(summary.byCategory.first.name, 'Makanan');
      expect(summary.byCategory.first.amount, 25000);
      expect(summary.topExpenses, hasLength(2));
      expect(summary.topExpenses.first.note, 'makan siang');
      expect(summary.isEmpty, isFalse);
    },
  );

  test('bulan kosong menghasilkan nol', () async {
    final summary = await loadSummary(
      db,
      DateTime(2026, 11, 1),
      timezone: 'Asia/Jakarta',
    );

    expect(summary.income, 0);
    expect(summary.expense, 0);
    expect(summary.balance, 0);
    expect(summary.byCategory, isEmpty);
    expect(summary.topExpenses, isEmpty);
    expect(summary.isEmpty, isTrue);
  });

  test('top 5 hanya mengambil lima pengeluaran terbesar', () async {
    for (var index = 1; index <= 6; index++) {
      await insert(
        id: 'tx-$index',
        amount: index * 1000,
        note: 'item $index',
        occurredAt: wib(2026, 12, index),
      );
    }

    final summary = await loadSummary(
      db,
      DateTime(2026, 12, 1),
      timezone: 'Asia/Jakarta',
    );

    expect(summary.topExpenses, hasLength(5));
    expect(summary.topExpenses.first.amount, 6000);
    expect(summary.topExpenses.last.amount, 2000);
  });

  test('monthRange kalender dan tanggal gajian', () {
    final calendar = monthRange(DateTime.utc(2026, 12, 10), 'Asia/Jakarta');
    expect(calendar.localStart, tz.TZDateTime(location, 2026, 12, 1));
    expect(calendar.localEnd, tz.TZDateTime(location, 2027, 1, 1));
    expect(calendar.startUtc, tz.TZDateTime(location, 2026, 12, 1).toUtc());

    final beforePayday = monthRange(
      DateTime.utc(2026, 12, 10),
      'Asia/Jakarta',
      paydayDay: 25,
    );
    expect(beforePayday.localStart, tz.TZDateTime(location, 2026, 11, 25));
    expect(beforePayday.localEnd, tz.TZDateTime(location, 2026, 12, 25));

    final afterPayday = monthRange(
      DateTime.utc(2026, 12, 26),
      'Asia/Jakarta',
      paydayDay: 25,
    );
    expect(afterPayday.localStart, tz.TZDateTime(location, 2026, 12, 25));
    expect(afterPayday.localEnd, tz.TZDateTime(location, 2027, 1, 25));
  });

  test('periodStartMonth mengikuti tanggal gajian', () {
    expect(
      periodStartMonth(
        DateTime.utc(2026, 12, 10),
        'Asia/Jakarta',
        paydayDay: 25,
      ),
      DateTime(2026, 11, 1),
    );
    expect(
      periodStartMonth(
        DateTime.utc(2026, 12, 26),
        'Asia/Jakarta',
        paydayDay: 25,
      ),
      DateTime(2026, 12, 1),
    );
  });

  test('batas bulan memakai WIB, bukan UTC', () async {
    await insert(
      id: 'last-minute',
      amount: 10000,
      occurredAt: wib(2026, 12, 31, 23, 59),
    );
    await insert(
      id: 'next-month',
      amount: 20000,
      occurredAt: wib(2027, 1, 1, 0, 1),
    );

    final summary = await loadSummary(
      db,
      DateTime(2026, 12, 1),
      timezone: 'Asia/Jakarta',
    );

    expect(summary.expense, 10000);
  });

  test('periode gajian memakai batas 25 WIB', () async {
    await insert(id: 'a', amount: 1000, occurredAt: wib(2026, 11, 24, 23, 59));
    await insert(id: 'b', amount: 2000, occurredAt: wib(2026, 11, 25, 0, 0));
    await insert(id: 'c', amount: 3000, occurredAt: wib(2026, 12, 24, 23, 59));
    await insert(id: 'd', amount: 4000, occurredAt: wib(2026, 12, 25, 0, 0));

    final periodStart = periodStartMonth(
      DateTime.utc(2026, 12, 10),
      'Asia/Jakarta',
      paydayDay: 25,
    );
    final summary = await loadSummary(
      db,
      periodStart,
      timezone: 'Asia/Jakarta',
      paydayDay: 25,
    );

    expect(summary.expense, 5000);
  });
}
