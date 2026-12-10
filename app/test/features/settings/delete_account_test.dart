import 'package:catat/core/analytics/analytics.dart';
import 'package:catat/core/auth/auth_providers.dart';
import 'package:catat/core/auth/auth_service.dart';
import 'package:catat/core/db/app_database.dart';
import 'package:catat/core/sync/sync_providers.dart';
import 'package:catat/features/notifications/notification_scheduler.dart';
import 'package:catat/features/settings/delete_account_controller.dart';
import 'package:catat/features/settings/delete_account_screen.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
  final now = DateTime.utc(2026, 12, 10, 12);
  late AppDatabase db;
  late InMemorySecureStore store;
  late FakeAuthService auth;
  late FakeAccountService accounts;
  late TestNotificationScheduler scheduler;
  late RecordingAnalytics analytics;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    store = InMemorySecureStore();
    await store.setOnboardingDone(true);
    auth = FakeAuthService(
      session: const AuthSession(userId: 'fake-user', isAnonymous: true),
    );
    accounts = FakeAccountService();
    scheduler = TestNotificationScheduler();
    analytics = RecordingAnalytics();
    await db.transactionDao.insertTransaction(
      TransactionsCompanion.insert(
        id: 'tx-1',
        clientId: 'client-1',
        amount: 25000,
        occurredAt: now,
        createdAt: now,
        updatedAt: now,
        status: const Value('confirmed'),
        syncStatus: const Value('synced'),
      ),
    );
  });

  tearDown(() async {
    await db.close();
  });

  Future<ProviderContainer> makeContainer() async {
    final container = ProviderContainer(
      overrides: [
        authServiceProvider.overrideWithValue(auth),
        profileRepositoryProvider.overrideWithValue(TestProfileRepository()),
        secureStoreProvider.overrideWithValue(store),
        databaseProvider.overrideWithValue(db),
        accountServiceProvider.overrideWithValue(accounts),
        notificationSchedulerProvider.overrideWithValue(scheduler),
        analyticsProvider.overrideWithValue(analytics),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  Future<void> pumpScreen(
    WidgetTester tester,
    ProviderContainer container,
  ) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: DeleteAccountScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('hapus akun sukses menghapus data lokal dan sesi', (
    tester,
  ) async {
    final container = await makeContainer();
    await pumpScreen(tester, container);

    final button = find.widgetWithText(
      FilledButton,
      'Hapus akun dan semua data',
    );
    expect(tester.widget<FilledButton>(button).onPressed, isNull);

    await tester.enterText(find.byType(TextField), 'hapus');
    await tester.pump();
    expect(tester.widget<FilledButton>(button).onPressed, isNull);

    await tester.enterText(find.byType(TextField), 'HAPUS');
    await tester.pump();
    expect(tester.widget<FilledButton>(button).onPressed, isNotNull);

    await tester.tap(button);
    await tester.pump();
    await tester.runAsync(() async {
      for (var i = 0; i < 40; i++) {
        if (container.read(deleteAccountControllerProvider).done) break;
        await Future<void>.delayed(const Duration(milliseconds: 25));
      }
    });
    await tester.pump();

    expect(accounts.calls, 1);
    expect(accounts.lastConfirm, 'HAPUS');
    expect(await db.transactionDao.count(), 0);
    expect(await store.onboardingDone(), isFalse);
    expect(auth.signOutCalls, 1);
    expect(scheduler.cancelAllCalls, 1);
    expect(analytics.events.containsKey('account_deleted'), isTrue);
  });

  testWidgets('gagal reauth mempertahankan data dan menampilkan pesan', (
    tester,
  ) async {
    accounts
      ..fail = true
      ..failCode = 'reauth_required'
      ..failMessage =
          'Sesi terlalu lama. Masuk ulang lewat Tautkan akun, lalu coba lagi.';
    final container = await makeContainer();
    await pumpScreen(tester, container);

    await tester.enterText(find.byType(TextField), 'HAPUS');
    await tester.pump();
    await tester.tap(
      find.widgetWithText(FilledButton, 'Hapus akun dan semua data'),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Sesi terlalu lama'), findsOneWidget);
    expect(await db.transactionDao.count(), 1);
    expect(auth.signOutCalls, 0);
    expect(analytics.events.containsKey('account_deleted'), isFalse);
  });
}
