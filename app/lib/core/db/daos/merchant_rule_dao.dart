import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/merchant_rules.dart';

part 'merchant_rule_dao.g.dart';

@DriftAccessor(tables: [MerchantRules])
class MerchantRuleDao extends DatabaseAccessor<AppDatabase>
    with _$MerchantRuleDaoMixin {
  MerchantRuleDao(super.db);

  Stream<List<MerchantRule>> watchAll() {
    final query = select(merchantRules)
      ..orderBy([(r) => OrderingTerm.asc(r.pattern)]);
    return query.watch();
  }

  Future<List<MerchantRule>> all() {
    return select(merchantRules).get();
  }

  Future<MerchantRule?> byPattern(String pattern) {
    return (select(
      merchantRules,
    )..where((r) => r.pattern.equals(pattern))).getSingleOrNull();
  }

  Future<void> upsertLocal({
    required String pattern,
    required String categoryId,
    required DateTime now,
  }) {
    return into(merchantRules).insertOnConflictUpdate(
      MerchantRulesCompanion.insert(
        pattern: pattern,
        categoryId: categoryId,
        createdAt: now,
        updatedAt: now,
        syncStatus: const Value('pending'),
      ),
    );
  }

  Future<List<MerchantRule>> pending() {
    return (select(
      merchantRules,
    )..where((r) => r.syncStatus.equals('pending'))).get();
  }

  Future<void> markSynced(List<String> patterns) {
    if (patterns.isEmpty) return Future.value();
    return (update(merchantRules)..where((r) => r.pattern.isIn(patterns)))
        .write(const MerchantRulesCompanion(syncStatus: Value('synced')));
  }

  Future<void> upsertServerRows(List<MerchantRulesCompanion> rows) {
    return batch((batch) {
      for (final row in rows) {
        batch.insert(
          merchantRules,
          row,
          onConflict: DoUpdate((_) => row, target: [merchantRules.pattern]),
        );
      }
    });
  }

  Future<void> applyServerRules(List<MerchantRulesCompanion> rows) async {
    await transaction(() async {
      for (final row in rows) {
        final pattern = row.pattern.value;
        final existing = await byPattern(pattern);
        if (existing != null && existing.syncStatus == 'pending') continue;
        await into(merchantRules).insert(
          row,
          onConflict: DoUpdate((_) => row, target: [merchantRules.pattern]),
        );
      }
    });
  }

  Future<void> deletePattern(String pattern) {
    return (delete(
      merchantRules,
    )..where((r) => r.pattern.equals(pattern))).go();
  }

  Future<void> deleteAll() {
    return delete(merchantRules).go();
  }
}
