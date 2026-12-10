import 'package:catat/core/auth/auth_providers.dart';
import 'package:catat/core/auth/bootstrap_controller.dart';
import 'package:catat/core/db/app_database.dart';
import 'package:catat/core/sync/sync_providers.dart';
import 'package:catat/features/summary/summary_controller.dart';
import 'package:catat/features/summary/summary_queries.dart';
import 'package:catat/features/summary/summary_screen.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../helpers/fakes.dart';

void main() {
  late AppDatabase db;
  late tz.Location location;
  late DateTime now;

  setUpAll(() async {
    initializeSummaryTimezones();
    location = tz.getLocation('Asia/Jakarta');
    now = tz.TZDateTime(location, 2026, 12, 10, 12).toUtc();
    await initializeDateFormatting('id_ID');
  });

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await db.categoryDao.upsertAll([
      CategoriesCompanion.insert(
        id: 'cat-makan',
        name: 'Makanan',
        createdAt: now,
        updatedAt: now,
      ),
      CategoriesCompanion.insert(
        id: 'cat-gaji',
        name: 'Gaji',
        kind: const Value('income'),
        createdAt: now,
        updatedAt: now,
      ),
    ]);
    await db.transactionDao.insertAll([
      TransactionsCompanion.insert(
        id: 't1',
        clientId: 'c1',
        amount: 25000,
        categoryId: const Value('cat-makan'),
        note: const Value('makan siang'),
        occurredAt: tz.TZDateTime(location, 2026, 12, 5).toUtc(),
        createdAt: now,
        updatedAt: now,
        status: const Value('confirmed'),
        syncStatus: const Value('synced'),
      ),
      TransactionsCompanion.insert(
        id: 't2',
        clientId: 'c2',
        amount: 100000,
        kind: const Value('income'),
        categoryId: const Value('cat-gaji'),
        note: const Value('gaji'),
        occurredAt: tz.TZDateTime(location, 2026, 12, 7).toUtc(),
        createdAt: now,
        updatedAt: now,
        status: const Value('confirmed'),
        syncStatus: const Value('synced'),
      ),
    ]);
  });

  tearDown(() async {
    await db.close();
  });

  Widget wrap() {
    return ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => now),
        summaryTimezoneProvider.overrideWithValue('Asia/Jakarta'),
        summaryPaydayProvider.overrideWithValue(null),
      ],
      child: const MaterialApp(home: Scaffold(body: SummaryScreen())),
    );
  }

  testWidgets('ringkasan menampilkan kartu profil akun', (tester) async {
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => now),
        summaryTimezoneProvider.overrideWithValue('Asia/Jakarta'),
        summaryPaydayProvider.overrideWithValue(null),
        authServiceProvider.overrideWithValue(FakeAuthService()),
        profileRepositoryProvider.overrideWithValue(TestProfileRepository()),
        secureStoreProvider.overrideWithValue(InMemorySecureStore()),
      ],
    );
    addTearDown(container.dispose);
    await container.read(bootstrapProvider.future);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: Scaffold(body: SummaryScreen())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Akun anonim'), findsOneWidget);
    expect(find.text('Tautkan'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets('menampilkan total, kategori, dan top pengeluaran', (
    tester,
  ) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    expect(find.text('Desember 2026'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Keluar'), findsOneWidget);
    expect(find.text('Sisa bulan ini'), findsOneWidget);
    expect(find.text('Rp100.000'), findsOneWidget);
    expect(find.text('Rp25.000'), findsWidgets);
    expect(find.text('Makanan'), findsWidgets);
    expect(find.text('5 pengeluaran terbesar'), findsOneWidget);
    expect(find.text('makan siang'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets('pindah bulan menampilkan empty state', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Bulan sebelumnya'));
    await tester.pumpAndSettle();

    expect(find.text('November 2026'), findsOneWidget);
    expect(find.text('Bulan ini masih lengang'), findsOneWidget);

    await tester.tap(find.byTooltip('Bulan berikutnya'));
    await tester.pumpAndSettle();

    expect(find.text('Desember 2026'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });

  testWidgets('bulan tanpa transaksi menampilkan ajakan catat', (tester) async {
    await db.transactionDao.softDelete('t1', now);
    await db.transactionDao.softDelete('t2', now);

    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    expect(find.text('Bulan ini masih lengang'), findsOneWidget);
    expect(find.text('Bilang sekarang'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 10));
  });
}
