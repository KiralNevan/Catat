import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/analytics/analytics.dart';
import '../../core/db/app_database.dart';
import '../../core/sync/sync_engine.dart';
import '../../core/sync/sync_providers.dart';

class CategoryController {
  CategoryController({
    required this.db,
    required this.sync,
    required this.uuid,
    required this.clock,
    required this.analytics,
  });

  final AppDatabase db;
  final SyncEngine sync;
  final Uuid uuid;
  final DateTime Function() clock;
  final Analytics analytics;

  Future<void> add({required String name, required String kind}) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty || trimmed.length > 40) {
      throw const FormatException('Nama kategori harus 1–40 karakter.');
    }
    if (kind != 'expense' && kind != 'income') {
      throw const FormatException('Jenis kategori tidak valid.');
    }

    final existing = await db.categoryDao.all();
    final duplicate = existing.any(
      (item) =>
          item.kind == kind && item.name.toLowerCase() == trimmed.toLowerCase(),
    );
    if (duplicate) {
      throw const FormatException('Kategori ini sudah ada.');
    }

    final now = clock();
    final maxOrder = existing
        .where((item) => item.kind == kind)
        .fold<int>(
          0,
          (max, item) => item.sortOrder > max ? item.sortOrder : max,
        );

    await db.categoryDao.insertCategory(
      CategoriesCompanion.insert(
        id: uuid.v4(),
        name: trimmed,
        kind: Value(kind),
        sortOrder: Value(maxOrder + 10),
        createdAt: now,
        updatedAt: now,
        syncStatus: const Value('pending'),
      ),
    );
    await analytics.capture(
      'category_changed',
      properties: const {'action': 'add'},
    );
    unawaited(sync.pushCategoryEdits());
  }
}

final categoryControllerProvider = Provider<CategoryController>((ref) {
  return CategoryController(
    db: ref.watch(databaseProvider),
    sync: ref.watch(syncEngineProvider),
    uuid: ref.watch(uuidProvider),
    clock: ref.watch(clockProvider),
    analytics: ref.watch(analyticsProvider),
  );
});
