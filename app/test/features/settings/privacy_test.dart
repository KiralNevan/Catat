import 'package:catat/core/analytics/analytics.dart';
import 'package:catat/core/auth/auth_providers.dart';
import 'package:catat/core/auth/bootstrap_controller.dart';
import 'package:catat/core/db/app_database.dart';
import 'package:catat/core/sync/sync_engine.dart';
import 'package:catat/core/sync/sync_providers.dart';
import 'package:catat/core/sync/sync_models.dart';
import 'package:catat/features/capture/capture_screen.dart';
import 'package:catat/features/settings/privacy_screen.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:uuid/uuid.dart';

import '../../helpers/fakes.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  final now = DateTime.utc(2026, 12, 10, 12);
  late AppDatabase db;
  late TestEdgeClient edge;
  late FakeConnectivity connectivity;
  late SyncEngine sync;
  late InMemorySecureStore store;
  late TestProfileRepository profiles;
  late FakeAuthService auth;
  late RecordingAnalytics analytics;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    edge = TestEdgeClient();
    connectivity = FakeConnectivity();
    sync = SyncEngine(
      db: db,
      api: edge,
      connectivity: connectivity,
      clock: () => now,
    );
    store = InMemorySecureStore();
    profiles = TestProfileRepository();
    auth = FakeAuthService();
    analytics = RecordingAnalytics();
  });

  tearDown(() async {
    await sync.dispose();
    await db.close();
  });

  Future<ProviderContainer> makeContainer() async {
    final container = ProviderContainer(
      overrides: [
        authServiceProvider.overrideWithValue(auth),
        profileRepositoryProvider.overrideWithValue(profiles),
        secureStoreProvider.overrideWithValue(store),
        databaseProvider.overrideWithValue(db),
        syncEngineProvider.overrideWithValue(sync),
        uuidProvider.overrideWithValue(const Uuid()),
        clockProvider.overrideWithValue(() => now),
        analyticsProvider.overrideWithValue(analytics),
      ],
    );
    addTearDown(container.dispose);
    await container.read(bootstrapProvider.future);
    return container;
  }

  Future<void> pumpCapture(
    WidgetTester tester,
    ProviderContainer container,
  ) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: Scaffold(body: CaptureScreen())),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('capture pertama meminta izin; Setuju menyimpan dan mengirim', (
    tester,
  ) async {
    edge.parseResult = ParseResult(
      items: [
        RemoteTransaction(
          id: 't1',
          clientId: 'c1',
          itemIndex: 0,
          kind: 'expense',
          amount: 25000,
          note: 'makan siang',
          occurredAt: now,
          status: 'confirmed',
          createdAt: now,
          updatedAt: now,
        ),
      ],
    );
    final container = await makeContainer();
    await pumpCapture(tester, container);

    await tester.enterText(find.byType(TextField), 'makan siang 25rb');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Biar kategori otomatis?'), findsOneWidget);
    await tester.tap(find.text('Setuju'));
    await tester.pumpAndSettle();

    expect(await store.llmConsentChoice(), 'granted');
    expect(profiles.profile.llmConsentAt, isNotNull);
    expect(edge.parseCalls, 1);
    final rows = await db.transactionDao.recent();
    expect(rows.single.status, 'confirmed');
  });

  testWidgets('Nanti menyimpan lokal needs_review tanpa memanggil AI', (
    tester,
  ) async {
    final container = await makeContainer();
    await pumpCapture(tester, container);

    await tester.enterText(find.byType(TextField), 'kopi 18rb');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(find.text('Biar kategori otomatis?'), findsOneWidget);
    await tester.tap(find.text('Nanti'));
    await tester.pumpAndSettle();

    expect(await store.llmConsentChoice(), 'declined');
    expect(edge.parseCalls, 0);
    final rows = await db.transactionDao.recent();
    expect(rows.single.status, 'needs_review');
    expect(await db.pendingCaptureDao.all(), hasLength(1));
  });

  testWidgets('privasi mencabut izin dan melepas antrean lokal', (
    tester,
  ) async {
    await store.setLlmConsentChoice('granted');
    final container = await makeContainer();
    await db.pendingCaptureDao.insertCapture(
      PendingCapturesCompanion.insert(
        clientId: 'pending-1',
        content: 'kopi 18rb',
        createdAt: now,
        nextAttemptAt: now,
      ),
    );
    await db.transactionDao.insertTransaction(
      TransactionsCompanion.insert(
        id: 'tx-1',
        clientId: 'pending-1',
        amount: 18000,
        occurredAt: now,
        createdAt: now,
        updatedAt: now,
        status: const Value('pending'),
        syncStatus: const Value('pending'),
      ),
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: PrivacyScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Aktif. Teks catatan dikirim ke AI.'), findsOneWidget);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(await store.llmConsentChoice(), 'declined');
    expect(profiles.profile.llmConsentAt, isNull);
    expect(await db.pendingCaptureDao.all(), isEmpty);
    final rows = await db.transactionDao.recent();
    expect(rows.single.status, 'needs_review');
    expect(analytics.events['llm_consent_changed'], {'granted': false});
  });
}
