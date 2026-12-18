import 'package:catat/core/auth/llm_consent.dart';
import 'package:catat/core/auth/llm_consent_provider.dart';
import 'package:catat/core/db/app_database.dart';
import 'package:catat/core/sync/sync_engine.dart';
import 'package:catat/core/sync/sync_models.dart';
import 'package:catat/core/sync/sync_providers.dart';
import 'package:catat/features/capture/capture_controller.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

import '../../helpers/fakes.dart';

void main() {
  final now = DateTime.utc(2026, 12, 9, 12);
  late AppDatabase db;
  late TestEdgeClient edge;
  late FakeConnectivity connectivity;
  late SyncEngine sync;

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
  });

  tearDown(() async {
    await sync.dispose();
    await db.close();
  });

  Future<void> waitForSync() async {
    for (var i = 0; i < 50; i++) {
      if ((await db.pendingCaptureDao.all()).isEmpty) return;
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
  }

  ProviderContainer makeContainer() {
    return ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        syncEngineProvider.overrideWithValue(sync),
        uuidProvider.overrideWithValue(const Uuid()),
        clockProvider.overrideWithValue(() => now),
        llmConsentProvider.overrideWithValue(LlmConsent.granted),
      ],
    );
  }

  test('submit menyimpan optimistic card lalu item server', () async {
    edge.parseResult = ParseResult(
      items: [
        RemoteTransaction(
          id: 't1',
          clientId: 'client-1',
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
    final container = makeContainer();
    addTearDown(container.dispose);

    final ok = await container
        .read(captureControllerProvider.notifier)
        .submit('makan siang 25rb');
    await waitForSync();

    expect(ok, isTrue);
    final rows = await db.transactionDao.recent();
    expect(rows, hasLength(1));
    expect(rows.single.amount, 25000);
    expect(rows.single.status, 'confirmed');
    expect(await db.pendingCaptureDao.all(), isEmpty);
  });

  test('submit menyimpan catatan tanpa nominal walau offline', () async {
    connectivity.online = false;
    final container = makeContainer();
    addTearDown(container.dispose);

    final ok = await container
        .read(captureControllerProvider.notifier)
        .submit('kopi 30rb');
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(ok, isTrue);
    final rows = await db.transactionDao.recent();
    expect(rows.single.note, 'kopi');
  });

  test('submit membersihkan nominal dan dompet dari catatan', () async {
    connectivity.online = false;
    final container = makeContainer();
    addTearDown(container.dispose);

    final ok = await container
        .read(captureControllerProvider.notifier)
        .submit('bakso malang 15000 bca');
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(ok, isTrue);
    final rows = await db.transactionDao.recent();
    expect(rows.single.note, 'bakso malang');
  });

  test('dompet tidak mengubah kategori makanan', () async {
    await db.categoryDao.upsertAll([
      CategoriesCompanion.insert(
        id: 'makanan',
        name: 'Makanan',
        createdAt: now,
        updatedAt: now,
        syncStatus: const Value('synced'),
      ),
      CategoriesCompanion.insert(
        id: 'transport',
        name: 'Transportasi',
        createdAt: now,
        updatedAt: now,
        syncStatus: const Value('synced'),
      ),
    ]);
    await db.walletDao.upsertAll([
      WalletsCompanion.insert(
        id: 'tunai',
        name: 'Tunai',
        isDefault: const Value(true),
        createdAt: now,
        updatedAt: now,
        syncStatus: const Value('synced'),
      ),
      WalletsCompanion.insert(
        id: 'ewallet',
        name: 'E-wallet',
        createdAt: now,
        updatedAt: now,
        syncStatus: const Value('synced'),
      ),
      WalletsCompanion.insert(
        id: 'bank',
        name: 'Rekening bank',
        createdAt: now,
        updatedAt: now,
        syncStatus: const Value('synced'),
      ),
    ]);
    connectivity.online = false;
    final container = makeContainer();
    addTearDown(container.dispose);

    final ok = await container
        .read(captureControllerProvider.notifier)
        .submit('es teh manis hangat 5000 gopay');
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(ok, isTrue);
    final row = (await db.transactionDao.recent()).single;
    expect(row.categoryId, 'makanan');
    expect(row.walletId, 'ewallet');
    expect(row.note, 'es teh manis hangat');
  });

  test('wallet rule belajar dipakai pada capture berikutnya', () async {
    await db.walletDao.upsertAll([
      WalletsCompanion.insert(
        id: 'tunai',
        name: 'Tunai',
        isDefault: const Value(true),
        createdAt: now,
        updatedAt: now,
        syncStatus: const Value('synced'),
      ),
      WalletsCompanion.insert(
        id: 'bank',
        name: 'Rekening bank',
        createdAt: now,
        updatedAt: now,
        syncStatus: const Value('synced'),
      ),
    ]);
    await db.walletRuleDao.upsertLocal(
      pattern: 'blue',
      walletId: 'bank',
      now: now,
    );
    connectivity.online = false;
    final container = makeContainer();
    addTearDown(container.dispose);

    final ok = await container
        .read(captureControllerProvider.notifier)
        .submit('kopi blue 20000');
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(ok, isTrue);
    final row = (await db.transactionDao.recent()).single;
    expect(row.walletId, 'bank');
    expect(row.note, 'kopi');
  });

  test('jual saham dikenali sebagai pemasukan Lain-lain', () async {
    await db.categoryDao.upsertAll([
      CategoriesCompanion.insert(
        id: 'lain-income',
        name: 'Lain-lain',
        kind: const Value('income'),
        createdAt: now,
        updatedAt: now,
        syncStatus: const Value('synced'),
      ),
    ]);
    connectivity.online = false;
    final container = makeContainer();
    addTearDown(container.dispose);

    final ok = await container
        .read(captureControllerProvider.notifier)
        .submit('jual saham untuk 10 juta');
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(ok, isTrue);
    final row = (await db.transactionDao.recent()).single;
    expect(row.kind, 'income');
    expect(row.categoryId, 'lain-income');
    expect(row.amount, 10000000);
    expect(row.note, 'jual saham');
  });

  test('source voice diteruskan ke edge dan baris lokal', () async {
    edge.parseResult = ParseResult(
      items: [
        RemoteTransaction(
          id: 't-voice',
          clientId: 'voice-client',
          itemIndex: 0,
          kind: 'expense',
          amount: 18000,
          note: 'ojol',
          occurredAt: now,
          status: 'confirmed',
          source: 'voice',
          createdAt: now,
          updatedAt: now,
        ),
      ],
    );
    final container = makeContainer();
    addTearDown(container.dispose);

    final ok = await container
        .read(captureControllerProvider.notifier)
        .submit('ojol 18rb', source: 'voice');
    await waitForSync();

    expect(ok, isTrue);
    expect(edge.lastSource, 'voice');
    final rows = await db.transactionDao.recent();
    expect(rows.single.source, 'voice');
  });

  test('saat offline catatan tetap tersimpan lokal', () async {
    connectivity.online = false;
    final container = makeContainer();
    addTearDown(container.dispose);

    final ok = await container
        .read(captureControllerProvider.notifier)
        .submit('kopi 18rb');

    expect(ok, isTrue);
    expect(await db.pendingCaptureDao.all(), hasLength(1));
    final rows = await db.transactionDao.recent();
    expect(rows, hasLength(1));
    expect(rows.single.status, 'pending');
  });

  test('offline lalu online mengirim antrean dan mengganti kartu', () async {
    connectivity.online = false;
    final container = makeContainer();
    addTearDown(container.dispose);

    final controller = container.read(captureControllerProvider.notifier);
    expect(await controller.submit('kopi 18rb'), isTrue);
    expect(await db.pendingCaptureDao.all(), hasLength(1));

    connectivity.online = true;
    edge.parseResult = ParseResult(
      items: [
        RemoteTransaction(
          id: 't-online',
          clientId: 'online',
          itemIndex: 0,
          kind: 'expense',
          amount: 18000,
          note: 'kopi',
          occurredAt: now,
          status: 'confirmed',
          createdAt: now,
          updatedAt: now,
        ),
      ],
    );
    await sync.pushPending();

    expect(await db.pendingCaptureDao.all(), isEmpty);
    final rows = await db.transactionDao.recent();
    expect(rows.single.status, 'confirmed');
    expect(rows.single.amount, 18000);
  });

  test('input kosong, tanpa nominal, panjang, dan >10 item ditolak', () async {
    final container = makeContainer();
    addTearDown(container.dispose);
    final controller = container.read(captureControllerProvider.notifier);

    expect(await controller.submit(''), isFalse);
    expect(container.read(captureControllerProvider).error, isNotNull);
    expect(await controller.submit('makan siang'), isFalse);
    expect(await controller.submit('a' * 501), isFalse);

    final many = List.generate(
      11,
      (index) => 'item${index + 1} 1rb',
    ).join(', ');
    expect(await controller.submit(many), isFalse);
    expect(await db.transactionDao.recent(), isEmpty);
  });
}
