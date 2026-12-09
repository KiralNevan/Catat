import 'package:catat/core/db/app_database.dart';
import 'package:catat/core/parser/category_matcher.dart';
import 'package:catat/core/sync/sync_engine.dart';
import 'package:catat/core/sync/sync_models.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
  final now = DateTime.utc(2026, 12, 9, 12);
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

  test('rule lokal pending dikirim lalu ditandai synced', () async {
    await db.merchantRuleDao.upsertLocal(
      pattern: 'indomaret',
      categoryId: 'cat-belanja',
      now: now,
    );

    expect(await db.merchantRuleDao.pending(), hasLength(1));
    await sync.pushMerchantRules();

    expect(edge.pushedRules.single.pattern, 'indomaret');
    expect(edge.pushedRules.single.categoryId, 'cat-belanja');
    expect(await db.merchantRuleDao.pending(), isEmpty);
  });

  test('rule dari server masuk ke lokal', () async {
    edge.rules = const [
      RemoteMerchantRule(pattern: 'alfamart', categoryId: 'cat-belanja'),
    ];

    await sync.pullMerchantRules();

    final rule = await db.merchantRuleDao.byPattern('alfamart');
    expect(rule!.categoryId, 'cat-belanja');
    expect(rule.syncStatus, 'synced');
  });

  test('rule lokal pending tidak ditimpa pull server', () async {
    await db.merchantRuleDao.upsertLocal(
      pattern: 'indomaret',
      categoryId: 'cat-makan',
      now: now,
    );
    edge.rules = const [
      RemoteMerchantRule(pattern: 'indomaret', categoryId: 'cat-belanja'),
    ];

    await sync.pullMerchantRules();

    final rule = await db.merchantRuleDao.byPattern('indomaret');
    expect(rule!.categoryId, 'cat-makan');
    expect(rule.syncStatus, 'pending');
  });

  test('pending rule dipakai matcher lokal', () async {
    await db.categoryDao.upsertAll([
      CategoriesCompanion.insert(
        id: 'cat-belanja',
        name: 'Belanja',
        createdAt: now,
        updatedAt: now,
      ),
    ]);
    await db.merchantRuleDao.upsertLocal(
      pattern: 'indomaret',
      categoryId: 'cat-belanja',
      now: now,
    );

    final rules = await db.merchantRuleDao.all();
    final categories = await db.categoryDao.all();
    expect(matchCategory('indomaret 20rb', rules, categories), 'cat-belanja');
  });
}
