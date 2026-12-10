import 'package:catat/core/auth/llm_consent.dart';
import 'package:catat/core/auth/llm_consent_provider.dart';
import 'package:catat/core/db/app_database.dart';
import 'package:catat/core/sync/sync_engine.dart';
import 'package:catat/core/sync/sync_providers.dart';
import 'package:catat/features/capture/capture_controller.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

import '../../helpers/fakes.dart';

void main() {
  final now = DateTime.utc(2026, 12, 10, 12);
  late AppDatabase db;
  late TestEdgeClient edge;
  late SyncEngine sync;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    edge = TestEdgeClient();
    sync = SyncEngine(
      db: db,
      api: edge,
      connectivity: FakeConnectivity(online: false),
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
        id: 'cat-gaji',
        name: 'Gaji',
        kind: const Value('income'),
        createdAt: now,
        updatedAt: now,
      ),
    ]);
    await db.walletDao.insertWallet(
      WalletsCompanion.insert(
        id: 'wallet-tunai',
        name: 'Tunai',
        isDefault: const Value(true),
        createdAt: now,
        updatedAt: now,
      ),
    );
    await db.walletDao.insertWallet(
      WalletsCompanion.insert(
        id: 'wallet-ewallet',
        name: 'E-wallet',
        createdAt: now,
        updatedAt: now,
      ),
    );
  });

  tearDown(() async {
    await sync.dispose();
    await db.close();
  });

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

  test('gajian menjadi income kategori Gaji dan dompet default', () async {
    final container = makeContainer();
    addTearDown(container.dispose);

    final ok = await container
        .read(captureControllerProvider.notifier)
        .submit('gajian 5jt');
    expect(ok, isTrue);

    final row = (await db.transactionDao.recent()).single;
    expect(row.kind, 'income');
    expect(row.categoryId, 'cat-gaji');
    expect(row.walletId, 'wallet-tunai');
  });

  test('sinyal gopay memilih E-wallet', () async {
    final container = makeContainer();
    addTearDown(container.dispose);

    final ok = await container
        .read(captureControllerProvider.notifier)
        .submit('pakai gopay makan 25rb');
    expect(ok, isTrue);

    final row = (await db.transactionDao.recent()).single;
    expect(row.walletId, 'wallet-ewallet');
    expect(row.categoryId, 'cat-makan');
  });

  test('tanpa sinyal dompet memakai default', () async {
    final container = makeContainer();
    addTearDown(container.dispose);

    await container
        .read(captureControllerProvider.notifier)
        .submit('makan 25rb');

    final row = (await db.transactionDao.recent()).single;
    expect(row.walletId, 'wallet-tunai');
  });

  test('dapat transferan dikenali sebagai income', () async {
    final container = makeContainer();
    addTearDown(container.dispose);

    await container
        .read(captureControllerProvider.notifier)
        .submit('dapat transferan 200rb');

    final row = (await db.transactionDao.recent()).single;
    expect(row.kind, 'income');
    expect(row.categoryId, 'cat-gaji');
  });
}
