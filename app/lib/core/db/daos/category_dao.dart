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
}
