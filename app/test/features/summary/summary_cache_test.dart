import 'dart:async';

import 'package:catat/core/auth/auth_providers.dart';
import 'package:catat/core/auth/bootstrap_controller.dart';
import 'package:catat/core/db/app_database.dart';
import 'package:catat/core/sync/sync_providers.dart';
import 'package:catat/features/summary/summary_controller.dart';
import 'package:catat/features/summary/summary_queries.dart';
import 'package:catat/features/summary/summary_screen.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../helpers/fakes.dart';

void main() {
  setUpAll(() async {
    initializeSummaryTimezones();
    await initializeDateFormatting('id_ID');
  });

  testWidgets('cache ringkasan tampil saat data baru masih dimuat', (
    tester,
  ) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final now = DateTime.utc(2026, 12, 10, 12);
    final pending = Completer<MonthlySummary>();
    final cached = MonthlySummary(
      income: 0,
      expense: 65900,
      balance: -65900,
      byCategory: const [
        CategoryTotal(name: 'Belanja', amount: 30900),
        CategoryTotal(name: 'Nongkrong', amount: 30000),
        CategoryTotal(name: 'Makanan', amount: 5000),
      ],
      topExpenses: const [],
      range: DateRange(
        startUtc: DateTime.utc(2026, 12, 1),
        endUtc: DateTime.utc(2027, 1, 1),
        localStart: DateTime(2026, 12, 1),
        localEnd: DateTime(2027, 1, 1),
      ),
    );
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => now),
        authServiceProvider.overrideWithValue(FakeAuthService()),
        profileRepositoryProvider.overrideWithValue(TestProfileRepository()),
        secureStoreProvider.overrideWithValue(InMemorySecureStore()),
        summaryTimezoneProvider.overrideWithValue('Asia/Jakarta'),
        summaryPaydayProvider.overrideWithValue(null),
        summaryProvider.overrideWith((ref) => pending.future),
      ],
    );
    addTearDown(container.dispose);
    await container.read(bootstrapProvider.future);
    final month = container.read(summaryMonthProvider);
    container.read(summaryCacheProvider.notifier).set(month, cached);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: Scaffold(body: SummaryScreen())),
      ),
    );
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('-Rp65.900'), findsOneWidget);

    pending.complete(cached);
    await tester.pumpAndSettle();
  });
}
