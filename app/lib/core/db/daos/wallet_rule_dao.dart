import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/wallet_rules.dart';

part 'wallet_rule_dao.g.dart';

@DriftAccessor(tables: [WalletRules])
class WalletRuleDao extends DatabaseAccessor<AppDatabase>
    with _$WalletRuleDaoMixin {
  WalletRuleDao(super.db);

  Stream<List<WalletRule>> watchAll() {
    final query = select(walletRules)
      ..orderBy([(r) => OrderingTerm.asc(r.pattern)]);
    return query.watch();
  }

  Future<List<WalletRule>> all() {
    return select(walletRules).get();
  }

  Future<WalletRule?> byPattern(String pattern) {
    return (select(
      walletRules,
    )..where((r) => r.pattern.equals(pattern))).getSingleOrNull();
  }

  Future<void> upsertLocal({
    required String pattern,
    required String walletId,
    required DateTime now,
  }) {
    return into(walletRules).insertOnConflictUpdate(
      WalletRulesCompanion.insert(
        pattern: pattern,
        walletId: walletId,
        createdAt: now,
        updatedAt: now,
        syncStatus: const Value('pending'),
      ),
    );
  }

  Future<List<WalletRule>> pending() {
    return (select(
      walletRules,
    )..where((r) => r.syncStatus.equals('pending'))).get();
  }

  Future<void> markSynced(List<String> patterns) {
    if (patterns.isEmpty) return Future.value();
    return (update(walletRules)..where((r) => r.pattern.isIn(patterns))).write(
      const WalletRulesCompanion(syncStatus: Value('synced')),
    );
  }

  Future<void> applyServerRules(List<WalletRulesCompanion> rows) async {
    await transaction(() async {
      for (final row in rows) {
        final pattern = row.pattern.value;
        final existing = await byPattern(pattern);
        if (existing != null && existing.syncStatus == 'pending') continue;
        await into(walletRules).insert(
          row,
          onConflict: DoUpdate((_) => row, target: [walletRules.pattern]),
        );
      }
    });
  }

  Future<void> deletePattern(String pattern) {
    return (delete(walletRules)..where((r) => r.pattern.equals(pattern))).go();
  }

  Future<void> deleteAll() {
    return delete(walletRules).go();
  }
}
