import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/categories.dart';

part 'category_dao.g.dart';

@DriftAccessor(tables: [Categories])
class CategoryDao extends DatabaseAccessor<AppDatabase>
    with _$CategoryDaoMixin {
  CategoryDao(super.db);

  Stream<List<Category>> watchAll() {
    final query = select(categories)
      ..where((c) => c.deletedAt.isNull())
      ..orderBy([(c) => OrderingTerm.asc(c.sortOrder)]);
    return query.watch();
  }

  Future<List<Category>> all() {
    return (select(categories)..where((c) => c.deletedAt.isNull())).get();
  }

  Future<void> insertCategory(CategoriesCompanion entry) {
    return into(categories).insert(entry);
  }

  Future<void> upsertAll(List<CategoriesCompanion> rows) {
    return batch((batch) {
      for (final row in rows) {
        batch.insert(
          categories,
          row,
          onConflict: DoUpdate((_) => row, target: [categories.id]),
        );
      }
    });
  }

  Future<void> applyServerRows(List<CategoriesCompanion> rows) async {
    await transaction(() async {
      for (final row in rows) {
        final existing = await (select(
          categories,
        )..where((c) => c.id.equals(row.id.value))).getSingleOrNull();
        if (existing != null && existing.syncStatus == 'pending') continue;
        await into(categories).insert(
          row,
          onConflict: DoUpdate((_) => row, target: [categories.id]),
        );
      }
    });
  }

  Future<List<Category>> pending() {
    return (select(
      categories,
    )..where((c) => c.syncStatus.equals('pending'))).get();
  }

  Future<void> markSynced(List<String> ids) {
    if (ids.isEmpty) return Future.value();
    return (update(categories)..where((c) => c.id.isIn(ids))).write(
      const CategoriesCompanion(syncStatus: Value('synced')),
    );
  }

  Future<void> rename(String id, String name, DateTime now) {
    return (update(categories)..where((c) => c.id.equals(id))).write(
      CategoriesCompanion(
        name: Value(name),
        updatedAt: Value(now),
        syncStatus: const Value('pending'),
      ),
    );
  }

  Future<void> softDelete(String id, DateTime now) {
    return (update(categories)..where((c) => c.id.equals(id))).write(
      CategoriesCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        syncStatus: const Value('pending'),
      ),
    );
  }
}
