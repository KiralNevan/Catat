import 'package:catat/core/db/app_database.dart';
import 'package:catat/core/sync/sync_engine.dart';
import 'package:catat/core/sync/sync_providers.dart';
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

  final now = DateTime.utc(2026, 12, 9, 12);
  late AppDatabase db;
  late TestEdgeClient edge;
  late SyncEngine sync;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    edge = TestEdgeClient();
    sync = SyncEngine(
      db: db,
      api: edge,
      connectivity: FakeConnectivity(),
      clock: () => now,
    );

    await db.categoryDao.upsertAll([
      CategoriesCompanion.insert(
        id: 'cat-makan',
        name: 'Makanan',
        createdAt: now,
        updatedAt: now,
      ),
      CategoriesCompanion.insert(
        id: 'cat-belanja',
        name: 'Belanja',
        createdAt: now,
        updatedAt: now,
      ),
    ]);
    await db.walletDao.upsertAll([
      WalletsCompanion.insert(
        id: 'wallet-1',
        name: 'Tunai',
        isDefault: const Value(true),
        createdAt: now,
        updatedAt: now,
      ),
    ]);
    await db.transactionDao.insertTransaction(
      TransactionsCompanion.insert(
        id: 't1',
        clientId: 'c1',
        amount: 50000,
        note: const Value('belanja di indomaret'),
        rawText: const Value('belanja di indomaret 50rb'),
        occurredAt: now,
        categoryId: const Value('cat-makan'),
        walletId: const Value('wallet-1'),
        createdAt: now.subtract(const Duration(minutes: 5)),
        updatedAt: now.subtract(const Duration(minutes: 2)),
        status: const Value('confirmed'),
        syncStatus: const Value('synced'),
      ),
    );
  });

  tearDown(() async {
    await sync.dispose();
    await db.close();
  });

  testWidgets('koreksi kategori menawarkan dan menyimpan selalu', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          syncEngineProvider.overrideWithValue(sync),
          clockProvider.overrideWithValue(() => now),
        ],
        child: const MaterialApp(
          home: Scaffold(body: TransactionHistoryList()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('belanja di indomaret'));
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey('transaction-category-expense')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Belanja').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Selalu untuk'), findsOneWidget);
    await tester.tap(find.text('Ya, selalu'));
    await tester.pumpAndSettle();

    final rule = await db.merchantRuleDao.byPattern('indomaret');
    expect(rule, isNotNull);
    expect(rule!.categoryId, 'cat-belanja');
    expect(rule.syncStatus, 'synced');
    expect(edge.pushedRules.single.pattern, 'indomaret');

    final saved = await db.transactionDao.byId('t1');
    expect(saved!.amount, 50000);
    expect(saved.categoryId, 'cat-belanja');

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });
}
