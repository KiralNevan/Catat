import 'package:catat/core/db/app_database.dart';
import 'package:catat/core/sync/sync_engine.dart';
import 'package:catat/core/sync/sync_models.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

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
      connectivity: FakeConnectivity(),
      clock: () => now,
    );
    await db.walletDao.insertWallet(
      WalletsCompanion.insert(
        id: 'tunai',
        name: 'Tunai',
        isDefault: const Value(true),
        openingBalance: const Value(10000),
        createdAt: now,
        updatedAt: now,
        syncStatus: const Value('synced'),
      ),
    );
    await db.walletDao.insertWallet(
      WalletsCompanion.insert(
        id: 'ewallet',
        name: 'E-wallet',
        openingBalance: const Value(5000),
        createdAt: now,
        updatedAt: now,
        syncStatus: const Value('synced'),
      ),
    );
    await db.walletDao.insertWallet(
      WalletsCompanion.insert(
        id: 'bank',
        name: 'Rekening bank',
        createdAt: now,
        updatedAt: now,
        syncStatus: const Value('synced'),
      ),
    );
  });

  tearDown(() async {
    await sync.dispose();
    await db.close();
  });

  Future<void> insertTx({
    required String id,
    required int amount,
    required String kind,
    required String walletId,
    DateTime? deletedAt,
  }) {
    return db.transactionDao.insertTransaction(
      TransactionsCompanion.insert(
        id: id,
        clientId: 'client-$id',
        amount: amount,
        kind: Value(kind),
        walletId: Value(walletId),
        occurredAt: now,
        createdAt: now,
        updatedAt: now,
        status: const Value('confirmed'),
        deletedAt: Value(deletedAt),
        syncStatus: const Value('synced'),
      ),
    );
  }

  test(
    'saldo = saldo awal + income - expense, soft delete tidak dihitung',
    () async {
      await insertTx(
        id: 'a',
        amount: 25000,
        kind: 'expense',
        walletId: 'tunai',
      );
      await insertTx(id: 'b', amount: 50000, kind: 'income', walletId: 'tunai');
      await insertTx(
        id: 'deleted',
        amount: 99999,
        kind: 'expense',
        walletId: 'tunai',
        deletedAt: now,
      );

      final balances = await db.walletDao.watchBalances().first;
      final tunai = balances.firstWhere((item) => item.id == 'tunai');
      final ewallet = balances.firstWhere((item) => item.id == 'ewallet');

      expect(tunai.balance, 10000 + 50000 - 25000);
      expect(ewallet.balance, 5000);
    },
  );

  test('setDefault hanya menyisakan satu default', () async {
    await db.walletDao.setDefault('ewallet', now);

    final wallets = await db.walletDao.all();
    final defaults = wallets.where((wallet) => wallet.isDefault).toList();
    expect(defaults, hasLength(1));
    expect(defaults.single.id, 'ewallet');
  });

  test('default ganda memilih satu dompet tanpa melempar', () async {
    await db.walletDao.insertWallet(
      WalletsCompanion.insert(
        id: 'duplikat',
        name: 'A default lain',
        isDefault: const Value(true),
        createdAt: now,
        updatedAt: now,
        syncStatus: const Value('synced'),
      ),
    );

    final wallet = await db.walletDao.defaultWallet();
    expect(wallet, isNotNull);
    expect(wallet!.isDefault, isTrue);
  });

  test('hapus default memindahkan default ke dompet lain', () async {
    await db.walletDao.softDelete('tunai', now);

    final wallets = await db.walletDao.all();
    expect(wallets.any((wallet) => wallet.id == 'tunai'), isFalse);
    expect(wallets.where((wallet) => wallet.isDefault), hasLength(1));
  });

  test('rename dan pending dikirim ke server', () async {
    await db.walletDao.rename('bank', 'Bank utama', now);
    await sync.pushWalletEdits();

    expect(edge.pushedWallets.any((wallet) => wallet.id == 'bank'), isTrue);
    expect(await db.walletDao.pending(), isEmpty);
  });

  test('pull server tidak menimpa wallet pending', () async {
    await db.walletDao.rename('bank', 'Bank lokal', now);
    await db.walletDao.applyServerRows([
      WalletsCompanion.insert(
        id: 'bank',
        name: 'Bank server',
        createdAt: now,
        updatedAt: now,
        syncStatus: const Value('synced'),
      ),
    ]);

    final wallet = (await db.walletDao.all()).firstWhere(
      (item) => item.id == 'bank',
    );
    expect(wallet.name, 'Bank lokal');
  });

  test('wallet baru dari server masuk lokal', () async {
    await db.walletDao.applyServerRows([
      WalletsCompanion.insert(
        id: 'baru',
        name: 'Dompet baru',
        createdAt: now,
        updatedAt: now,
        syncStatus: const Value('synced'),
      ),
    ]);

    expect(
      (await db.walletDao.all()).any((wallet) => wallet.id == 'baru'),
      isTrue,
    );
  });

  test('model edit wallet membawa default dan deleted', () {
    const edit = RemoteWalletEdit(
      id: 'x',
      name: 'X',
      openingBalance: 1000,
      isDefault: true,
    );
    expect(edit.isDefault, isTrue);
    expect(edit.deletedAt, isNull);
  });
}
