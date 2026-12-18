import 'package:catat/core/db/app_database.dart';
import 'package:catat/core/parser/wallet_matcher.dart';
import 'package:catat/core/sync/sync_engine.dart';
import 'package:catat/core/sync/sync_models.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
  final now = DateTime.utc(2026, 12, 18, 12);
  late AppDatabase db;
  late TestEdgeClient edge;
  late SyncEngine sync;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    edge = TestEdgeClient();
    sync = SyncEngine(
      db: db,
      api: edge,
      connectivity: FakeConnectivity(),
      clock: () => now,
    );
  });

  tearDown(() async {
    await sync.dispose();
    await db.close();
  });

  test('wallet rule lokal pending dikirim lalu ditandai synced', () async {
    await db.walletRuleDao.upsertLocal(
      pattern: 'blue',
      walletId: 'wallet-bank',
      now: now,
    );

    expect(await db.walletRuleDao.pending(), hasLength(1));
    await sync.pushWalletRules();

    expect(edge.pushedWalletRules.single.pattern, 'blue');
    expect(edge.pushedWalletRules.single.walletId, 'wallet-bank');
    expect(await db.walletRuleDao.pending(), isEmpty);
  });

  test('wallet rule dari server masuk ke lokal', () async {
    edge.walletRules = const [
      RemoteWalletRule(pattern: 'blue', walletId: 'wallet-bank'),
    ];

    await sync.pullWalletRules();

    final rule = await db.walletRuleDao.byPattern('blue');
    expect(rule!.walletId, 'wallet-bank');
    expect(rule.syncStatus, 'synced');
  });

  test('wallet rule lokal pending tidak ditimpa pull server', () async {
    await db.walletRuleDao.upsertLocal(
      pattern: 'blue',
      walletId: 'wallet-cash',
      now: now,
    );
    edge.walletRules = const [
      RemoteWalletRule(pattern: 'blue', walletId: 'wallet-bank'),
    ];

    await sync.pullWalletRules();

    final rule = await db.walletRuleDao.byPattern('blue');
    expect(rule!.walletId, 'wallet-cash');
    expect(rule.syncStatus, 'pending');
  });

  test('wallet rule dipakai matcher lokal', () async {
    await db.walletDao.upsertAll([
      WalletsCompanion.insert(
        id: 'wallet-bank',
        name: 'Rekening bank',
        createdAt: now,
        updatedAt: now,
      ),
    ]);
    await db.walletRuleDao.upsertLocal(
      pattern: 'blue',
      walletId: 'wallet-bank',
      now: now,
    );

    final rules = await db.walletRuleDao.all();
    final wallets = await db.walletDao.all();
    expect(matchWallet('kopi blue 20rb', wallets, rules: rules), 'wallet-bank');
  });
}
