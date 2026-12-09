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

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  DateTime wib(int day, [int hour = 12, int minute = 0]) {
    return tz.TZDateTime(location, 2026, 12, day, hour, minute).toUtc();
  }

  Future<void> insert({
    required String id,
    required int amount,
    required String kind,
    required DateTime occurredAt,
  }) {
    return db.transactionDao.insertTransaction(
      TransactionsCompanion.insert(
        id: id,
        clientId: 'client-$id',
        amount: amount,
        kind: Value(kind),
        occurredAt: occurredAt,
        createdAt: occurredAt,
        updatedAt: occurredAt,
        status: const Value('confirmed'),
        syncStatus: const Value('synced'),
      ),
    );
  }

  test('total ringkasan sama dengan jumlah kartu pada periode', () async {
    for (var index = 0; index < 100; index++) {
      await insert(
        id: 'tx-$index',
        amount: 1000 + index,
        kind: index.isEven ? 'expense' : 'income',
        occurredAt: wib(1 + (index % 28), 10, index % 60),
      );
    }
    await insert(
      id: 'boundary-end',
      amount: 7000,
      kind: 'expense',
      occurredAt: wib(31, 23, 59),
    );
    await insert(
      id: 'next-month',
      amount: 9000,
      kind: 'expense',
      occurredAt: tz.TZDateTime(location, 2027, 1, 1, 0, 1).toUtc(),
    );

    final range = monthRangeForPeriod(DateTime(2026, 12, 1), 'Asia/Jakarta');
    final summary = await loadSummary(
      db,
      DateTime(2026, 12, 1),
      timezone: 'Asia/Jakarta',
    );
    final cards = await db.transactionDao.inRange(range.startUtc, range.endUtc);

    final income = cards
        .where((card) => card.kind == 'income')
        .fold<int>(0, (sum, card) => sum + card.amount);
    final expense = cards
        .where((card) => card.kind == 'expense')
        .fold<int>(0, (sum, card) => sum + card.amount);

    expect(summary.income, income);
    expect(summary.expense, expense);
    expect(summary.balance, income - expense);
  });

  test('transaksi 23.59 WIB masuk, 00.01 WIB bulan depan tidak', () async {
    await insert(
      id: 'last',
      amount: 10000,
      kind: 'expense',
      occurredAt: wib(31, 23, 59),
    );
    await insert(
      id: 'next',
      amount: 20000,
      kind: 'expense',
      occurredAt: tz.TZDateTime(location, 2027, 1, 1, 0, 1).toUtc(),
    );

    final summary = await loadSummary(
      db,
      DateTime(2026, 12, 1),
      timezone: 'Asia/Jakarta',
    );

    expect(summary.expense, 10000);
  });
}
