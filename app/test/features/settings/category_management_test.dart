import 'package:catat/core/analytics/analytics.dart';
import 'package:catat/core/db/app_database.dart';
import 'package:catat/core/sync/sync_engine.dart';
import 'package:catat/core/sync/sync_providers.dart';
import 'package:catat/features/settings/category_management_screen.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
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
        id: 'cat-makan',
        name: 'Makanan',
        createdAt: now,
        updatedAt: now,
        syncStatus: const Value('synced'),
      ),
      CategoriesCompanion.insert(
        id: 'cat-gaji',
        name: 'Gaji',
        kind: const Value('income'),
        createdAt: now,
        updatedAt: now,
        syncStatus: const Value('synced'),
      ),
    ]);
  });

  tearDown(() async {
    await sync.dispose();
    await db.close();
  });

  Widget wrap() {
    return ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        syncEngineProvider.overrideWithValue(sync),
        analyticsProvider.overrideWithValue(analytics),
        clockProvider.overrideWithValue(() => now),
      ],
      child: const MaterialApp(home: CategoryManagementScreen()),
    );
  }

  testWidgets('kategori bisa diubah namanya', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    expect(find.text('Makanan'), findsOneWidget);
    expect(find.text('Pengeluaran'), findsOneWidget);
    expect(find.text('Pemasukan'), findsOneWidget);

    await tester.tap(find.byTooltip('Ubah nama').first);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Makan & Minum');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
    await tester.pumpAndSettle();

    final category = await db.categoryDao.all().then(
      (items) => items.firstWhere((item) => item.id == 'cat-makan'),
    );
    expect(category.name, 'Makan & Minum');
    expect(category.syncStatus, 'synced');
    expect(edge.pushedCategories.single.id, 'cat-makan');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets('kategori baru bisa ditambah dari footer', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tambah kategori'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Nongkrong');
    await tester.tap(find.widgetWithText(ChoiceChip, 'Pemasukan'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
    await tester.pumpAndSettle();

    final categories = await db.categoryDao.all();
    final added = categories.firstWhere((item) => item.name == 'Nongkrong');
    expect(added.kind, 'income');
    expect(added.syncStatus, 'synced');
    expect(edge.pushedCategories.single.kind, 'income');
    expect(analytics.events.containsKey('category_changed'), isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets('kategori bisa dihapus dari daftar', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Hapus').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Makanan'), findsNothing);
    final remaining = await db.categoryDao.all();
    expect(remaining.any((item) => item.id == 'cat-makan'), isFalse);
    expect(analytics.events.containsKey('category_changed'), isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });
}
