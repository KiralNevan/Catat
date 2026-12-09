import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/sync_outbox.dart';

part 'outbox_dao.g.dart';

@DriftAccessor(tables: [SyncOutbox])
class OutboxDao extends DatabaseAccessor<AppDatabase> with _$OutboxDaoMixin {
  OutboxDao(super.db);

  Future<void> enqueue(SyncOutboxCompanion entry) {
    return into(syncOutbox).insert(entry);
  }

  Future<List<SyncOutboxData>> listReady(DateTime now) {
    final query = select(syncOutbox)
      ..where(
        (o) =>
            o.attempts.isSmallerThanValue(5) &
            o.nextAttemptAt.isSmallerOrEqualValue(now),
      )
      ..orderBy([(o) => OrderingTerm.asc(o.createdAt)]);
    return query.get();
  }

  Future<void> markAttempt(String id, String error, DateTime now) async {
    final row = await (select(syncOutbox)..where((o) => o.id.equals(id)))
        .getSingleOrNull();
    if (row == null) return;
    final attempts = row.attempts + 1;
    final backoffSeconds = switch (attempts) {
      1 => 2,
      2 => 4,
      3 => 8,
      4 => 16,
      _ => 32,
    };
    await (update(syncOutbox)..where((o) => o.id.equals(id))).write(
      SyncOutboxCompanion(
        attempts: Value(attempts),
        lastError: Value(error),
        nextAttemptAt: Value(now.add(Duration(seconds: backoffSeconds))),
      ),
    );
  }

  Future<void> remove(String id) {
    return (delete(syncOutbox)..where((o) => o.id.equals(id))).go();
  }

  Future<int> count() async {
    final query = selectOnly(syncOutbox)..addColumns([syncOutbox.id.count()]);
    final row = await query.getSingle();
    return row.read(syncOutbox.id.count()) ?? 0;
  }
}
