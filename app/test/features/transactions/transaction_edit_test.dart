import 'package:catat/core/analytics/analytics.dart';
import 'package:catat/core/db/app_database.dart';
import 'package:catat/core/sync/sync_engine.dart';
import 'package:catat/core/sync/sync_providers.dart';
import 'package:catat/features/transactions/undo_controller.dart';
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
  late RecordingAnalytics analytics;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    edge = TestEdgeClient();
    analytics = RecordingAnalytics();
    sync = SyncEngine(
      db: db,
      api: edge,
      connectivity: FakeConnectivity(),
      clock: () => now,
    );

    await db.categoryDao.upsertAll([
      CategoriesCompanion.insert(
        id: 'cat-1',
        name: 'Makanan',
        createdAt: now,
        updatedAt: now,
      ),
      CategoriesCompanion.insert(
        id: 'cat-2',
        name: 'Transportasi',
        createdAt: now,
        updatedAt: now,
      ),
      CategoriesCompanion.insert(
        id: 'cat-3',
        name: 'Gaji',
        kind: const Value('income'),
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
  });

  tearDown(() async {
    await sync.dispose();
    await db.close();
  });

  Future<void> insertTx({
    required String id,
    String? clientId,
    int itemIndex = 0,
    int amount = 25000,
    String? note,
    String? rawText,
    String? walletId,
  }) {
    return db.transactionDao.insertTransaction(
      TransactionsCompanion.insert(
        id: id,
        clientId: clientId ?? 'client-$id',
        itemIndex: Value(itemIndex),
        amount: amount,
        note: Value(note ?? 'makan siang'),
        rawText: Value(rawText),
        walletId: Value(walletId),
        occurredAt: now,
        createdAt: now.subtract(const Duration(minutes: 5)),
        updatedAt: now.subtract(const Duration(minutes: 2)),
        status: const Value('confirmed'),
        syncStatus: const Value('synced'),
      ),
    );
  }

  ProviderContainer makeContainer({
    Duration undoWindow = const Duration(seconds: 5),
  }) {
    return ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        syncEngineProvider.overrideWithValue(sync),
        analyticsProvider.overrideWithValue(analytics),
        clockProvider.overrideWithValue(() => now),
        undoWindowProvider.overrideWithValue(undoWindow),
      ],
    );
  }

  test(
    'saveEdit menyimpan nominal, kategori, dompet, tanggal, dan catatan',
    () async {
      await insertTx(id: 't1');
      final occurredAt = DateTime(2026, 12, 1, 8, 30);

      await db.transactionDao.saveEdit(
        id: 't1',
        amount: 30000,
        categoryId: 'cat-2',
        walletId: 'wallet-1',
        occurredAt: occurredAt,
        note: 'ojol ke kampus',
        now: now,
      );

      final row = await db.transactionDao.byId('t1');
      expect(row!.amount, 30000);
      expect(row.categoryId, 'cat-2');
      expect(row.walletId, 'wallet-1');
      expect(row.occurredAt, occurredAt);
      expect(row.note, 'ojol ke kampus');
      expect(row.syncStatus, 'pending');
      expect(row.status, 'confirmed');
    },
  );

  test(
    'hapus satu baris dari client yang sama menghapus semua dan undo mengembalikan',
    () async {
      await insertTx(id: 't1', clientId: 'multi', itemIndex: 0);
      await insertTx(id: 't2', clientId: 'multi', itemIndex: 1, note: 'ojol');
      final rows = await db.transactionDao.rowsByClientId('multi');
      final container = makeContainer();
      addTearDown(container.dispose);

      final entry = await container
          .read(undoControllerProvider.notifier)
          .deleteTransaction(rows.first);

      expect(entry!.isBatch, isTrue);
      expect(await db.transactionDao.recent(), isEmpty);

      await container.read(undoControllerProvider.notifier).undo();
      final restored = await db.transactionDao.recent();
      expect(restored, hasLength(2));
      expect(restored.every((row) => row.syncStatus == 'pending'), isTrue);
    },
  );

  test('undo setelah jendela habis tidak mengembalikan transaksi', () async {
    await insertTx(id: 't1');
    final row = (await db.transactionDao.byId('t1'))!;
    final container = makeContainer(
      undoWindow: const Duration(milliseconds: 30),
    );
    addTearDown(container.dispose);

    await container
        .read(undoControllerProvider.notifier)
        .deleteTransaction(row);
    expect(container.read(undoControllerProvider), isNotNull);

    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(container.read(undoControllerProvider), isNull);

    await container.read(undoControllerProvider.notifier).undo();
    expect(await db.transactionDao.recent(), isEmpty);
  });

  testWidgets('sheet mengubah nominal dan mencatat analitik', (tester) async {
    await insertTx(id: 't1', note: 'makan siang');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          syncEngineProvider.overrideWithValue(sync),
          analyticsProvider.overrideWithValue(analytics),
          clockProvider.overrideWithValue(() => now),
        ],
        child: const MaterialApp(
          home: Scaffold(body: TransactionHistoryList()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('makan siang'));
    await tester.pumpAndSettle();

    expect(find.text('Ubah transaksi'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, '30000');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    final row = await db.transactionDao.byId('t1');
    expect(row!.amount, 30000);
    expect(analytics.events.containsKey('capture_edited'), isTrue);
    expect(edge.pushedEdits.single.id, 't1');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets('dropdown kategori dan dompet memakai latar opaque', (
    tester,
  ) async {
    await insertTx(id: 't1', note: 'makan siang');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          syncEngineProvider.overrideWithValue(sync),
          analyticsProvider.overrideWithValue(analytics),
          clockProvider.overrideWithValue(() => now),
        ],
        child: const MaterialApp(
          home: Scaffold(body: TransactionHistoryList()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('makan siang'));
    await tester.pumpAndSettle();

    final dropdowns = tester
        .widgetList<DropdownButton<String>>(find.byType(DropdownButton<String>))
        .toList();
    expect(dropdowns, hasLength(3));
    final scheme = Theme.of(
      tester.element(find.text('Ubah transaksi')),
    ).colorScheme;
    for (final dropdown in dropdowns) {
      expect(dropdown.dropdownColor, scheme.surfaceContainerHigh);
    }

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets('jenis bisa diubah dari pengeluaran ke pemasukan', (
    tester,
  ) async {
    await insertTx(id: 't1', note: 'makan siang');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          syncEngineProvider.overrideWithValue(sync),
          analyticsProvider.overrideWithValue(analytics),
          clockProvider.overrideWithValue(() => now),
        ],
        child: const MaterialApp(
          home: Scaffold(body: TransactionHistoryList()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('makan siang'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('transaction-kind')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pemasukan').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('transaction-category-income')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gaji').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Simpan'));
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    final row = await db.transactionDao.byId('t1');
    expect(row!.kind, 'income');
    expect(row.categoryId, 'cat-3');
    expect(edge.pushedEdits.single.kind, 'income');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets('koreksi dompet menawarkan dan menyimpan selalu', (tester) async {
    await db.walletDao.upsertAll([
      WalletsCompanion.insert(
        id: 'wallet-2',
        name: 'Rekening bank',
        createdAt: now,
        updatedAt: now,
      ),
    ]);
    await insertTx(
      id: 't1',
      note: 'blue',
      rawText: 'blue 20rb',
      walletId: 'wallet-1',
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          syncEngineProvider.overrideWithValue(sync),
          analyticsProvider.overrideWithValue(analytics),
          clockProvider.overrideWithValue(() => now),
        ],
        child: const MaterialApp(
          home: Scaffold(body: TransactionHistoryList()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('blue'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('transaction-wallet')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rekening bank').last);
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Simpan'));
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Selalu untuk "blue"?'), findsOneWidget);
    await tester.tap(find.text('Ya, selalu'));
    await tester.pumpAndSettle();

    final rule = await db.walletRuleDao.byPattern('blue');
    expect(rule, isNotNull);
    expect(rule!.walletId, 'wallet-2');
    expect(edge.pushedWalletRules.single.pattern, 'blue');
    expect(analytics.events.containsKey('wallet_changed'), isTrue);
    expect(analytics.events.containsKey('wallet_rule_saved'), isTrue);

    final saved = await db.transactionDao.byId('t1');
    expect(saved!.walletId, 'wallet-2');

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets('nominal 0 ditolak dan tidak mengubah data', (tester) async {
    await insertTx(id: 't1', note: 'makan siang');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          syncEngineProvider.overrideWithValue(sync),
          analyticsProvider.overrideWithValue(analytics),
          clockProvider.overrideWithValue(() => now),
        ],
        child: const MaterialApp(
          home: Scaffold(body: TransactionHistoryList()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('makan siang'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, '0');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Nominal harus lebih dari 0.'), findsOneWidget);
    final row = await db.transactionDao.byId('t1');
    expect(row!.amount, 25000);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });
}
