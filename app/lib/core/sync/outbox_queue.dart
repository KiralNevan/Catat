import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../db/app_database.dart';

class OutboxQueue {
  OutboxQueue({required this.db, Uuid? uuid, DateTime Function()? clock})
      : _uuid = uuid ?? const Uuid(),
        _clock = clock ?? DateTime.now;

  final AppDatabase db;
  final Uuid _uuid;
  final DateTime Function() _clock;

  Future<String> enqueue({
    required String entity,
    required String entityId,
    required String operation,
    String? payload,
  }) async {
    final id = _uuid.v4();
    final now = _clock();
    await db.outboxDao.enqueue(
      SyncOutboxCompanion.insert(
        id: id,
        entity: entity,
        entityId: entityId,
        operation: operation,
        payload: Value(payload),
        nextAttemptAt: now,
        createdAt: now,
      ),
    );
    return id;
  }

  Future<List<SyncOutboxData>> nextBatch({int limit = 20}) async {
    final rows = await db.outboxDao.listReady(_clock());
    return rows.take(limit).toList();
  }

  Future<void> markDone(String id) => db.outboxDao.remove(id);

  Future<void> markFailed(String id, Object error) {
    return db.outboxDao.markAttempt(id, error.toString(), _clock());
  }

  Future<int> pendingCount() => db.outboxDao.count();
}
