import 'dart:convert';

import 'package:catat/core/analytics/analytics.dart';
import 'package:catat/core/db/app_database.dart';
import 'package:catat/core/sync/sync_engine.dart';
import 'package:catat/core/sync/sync_providers.dart';
import 'package:catat/features/transactions/transaction_list_controller.dart';
import 'package:catat/features/transactions/widgets/transaction_history_list.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../helpers/fakes.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> insertTx({
    required String id,
    required DateTime occurredAt,
    int amount = 25000,
    String kind = 'expense',
    String? note,
    String? clientId,
    int itemIndex = 0,
    String status = 'confirmed',
    DateTime? deletedAt,
    String? categoryId,
  }) {
    return db.transactionDao.insertTransaction(
      TransactionsCompanion.insert(
        id: id,
        clientId: clientId ?? 'client-$id',
        itemIndex: Value(itemIndex),
        kind: Value(kind),
        amount: amount,
        note: Value(note),
        occurredAt: occurredAt,
        status: Value(status),
        categoryId: Value(categoryId),
        createdAt: occurredAt,
        updatedAt: occurredAt,
        deletedAt: Value(deletedAt),
        syncStatus: const Value('synced'),
      ),
    );
  }

  Widget wrap() {
    return ProviderScope(
      overrides: [databaseProvider.overrideWithValue(db)],
      child: const MaterialApp(home: Scaffold(body: TransactionHistoryList())),
    );
  }

  test('dikelompokkan per hari, total benar, terbaru di atas', () async {
    final day1 = DateTime(2026, 12, 1, 9);
    final day2 = DateTime(2026, 12, 2, 8);
    await insertTx(id: 'a', occurredAt: day1, amount: 25000);
    await insertTx(
      id: 'b',
      occurredAt: day1.add(const Duration(hours: 3)),
      amount: 10000,
    );
    await insertTx(id: 'c', occurredAt: day2, amount: 50000);
    await insertTx(
      id: 'd',
      occurredAt: day2.add(const Duration(hours: 1)),
      amount: 100000,
      kind: 'income',
    );
    await insertTx(
      id: 'deleted',
      occurredAt: day1,
      deletedAt: day1,
      clientId: 'deleted-client',
    );

    final rows = await db.transactionDao.watchHistory().first;
    final groups = groupTransactionsByDay(rows);

    expect(groups, hasLength(2));
    expect(groups.first.day, DateTime(2026, 12, 2));
    expect(groups.first.expenseTotal, 50000);
    expect(groups.first.incomeTotal, 100000);
    expect(groups.first.netTotal, 50000);
    expect(groups.first.items.first.transaction.id, 'd');

    final firstDay = groups.last;
    expect(firstDay.items.map((item) => item.transaction.id), ['b', 'a']);
    expect(firstDay.expenseTotal, 35000);
  });

  test('nama kategori ikut terbaca dari tabel kategori', () async {
    final at = DateTime.now();
    await db.categoryDao.upsertAll([
      CategoriesCompanion.insert(
        id: 'cat-1',
        name: 'Makanan',
        createdAt: at,
        updatedAt: at,
        syncStatus: const Value('synced'),
      ),
    ]);
    await insertTx(id: 'a', occurredAt: at, categoryId: 'cat-1');

    final rows = await db.transactionDao.watchHistory().first;
    expect(rows.single.categoryName, 'Makanan');
  });

  test('label hari memakai bahasa Indonesia', () {
    final now = DateTime(2026, 12, 9, 15);
    expect(dayLabel(DateTime(2026, 12, 9), now), 'Hari ini');
    expect(dayLabel(DateTime(2026, 12, 8), now), 'Kemarin');
    expect(dayLabel(DateTime(2026, 12, 1), now), 'Selasa, 1 Desember');
  });

  testWidgets('menampilkan header hari dan kartu transaksi', (tester) async {
    final now = DateTime.now();
    await insertTx(id: 'a', occurredAt: now, note: 'makan siang');
    await insertTx(
      id: 'b',
      occurredAt: now.subtract(const Duration(hours: 1)),
      note: 'kopi',
      clientId: 'client-b',
    );

    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    expect(find.text('Hari ini'), findsOneWidget);
    expect(find.text('makan siang'), findsOneWidget);
    expect(find.text('kopi'), findsOneWidget);
    expect(find.text('-Rp25.000'), findsWidgets);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets('200 transaksi bisa dirender tanpa error', (tester) async {
    final now = DateTime.now();
    await db.transactionDao.insertAll([
      for (var index = 0; index < 200; index++)
        TransactionsCompanion.insert(
          id: 'tx-$index',
          clientId: 'client-$index',
          amount: 1000 + index,
          note: Value('catatan $index'),
          occurredAt: now.subtract(Duration(minutes: index)),
          createdAt: now,
          updatedAt: now,
          syncStatus: const Value('synced'),
        ),
    ]);

    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(TransactionHistoryList), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, -1200));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets('koreksi chip menawarkan aturan selalu dan menyimpannya', (
    tester,
  ) async {
    final at = DateTime(2026, 12, 10, 12);
    final sync = SyncEngine(
      db: db,
      api: TestEdgeClient(),
      connectivity: FakeConnectivity(),
      clock: () => at,
    );
    addTearDown(sync.dispose);
    await db.categoryDao.upsertAll([
      CategoriesCompanion.insert(
        id: 'cat-makan',
        name: 'Makanan',
        createdAt: at,
        updatedAt: at,
        syncStatus: const Value('synced'),
      ),
      CategoriesCompanion.insert(
        id: 'cat-trans',
        name: 'Transportasi',
        createdAt: at,
        updatedAt: at,
        syncStatus: const Value('synced'),
      ),
    ]);
    await db.transactionDao.insertTransaction(
      TransactionsCompanion.insert(
        id: 'piscok-1',
        clientId: 'client-piscok',
        amount: 7000,
        note: const Value('piscok'),
        rawText: const Value('piscok 7000 BCA'),
        occurredAt: at,
        status: const Value('needs_review'),
        categoryCandidates: Value(
          jsonEncode([
            {'id': 'cat-makan', 'name': 'Makanan'},
            {'id': 'cat-trans', 'name': 'Transportasi'},
          ]),
        ),
        createdAt: at,
        updatedAt: at,
        syncStatus: const Value('synced'),
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          syncEngineProvider.overrideWithValue(sync),
          analyticsProvider.overrideWithValue(RecordingAnalytics()),
          clockProvider.overrideWithValue(() => at),
        ],
        child: const MaterialApp(
          home: Scaffold(body: TransactionHistoryList()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ActionChip, 'Makanan'));
    await tester.pumpAndSettle();

    expect(find.text('Selalu untuk "piscok"?'), findsOneWidget);
    await tester.tap(find.text('Ya, selalu'));
    await tester.pumpAndSettle();

    final rule = await db.merchantRuleDao.byPattern('piscok');
    expect(rule?.categoryId, 'cat-makan');
    final row = await db.transactionDao.byId('piscok-1');
    expect(row?.categoryId, 'cat-makan');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets('empty state muncul saat belum ada transaksi', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    expect(find.text('Belum ada transaksi'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });
}
