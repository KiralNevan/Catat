import 'package:catat/core/db/app_database.dart';
import 'package:catat/core/sync/outbox_queue.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  final now = DateTime.utc(2026, 12, 9, 12);

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('outbox enqueue, gagal, lalu selesai', () async {
    final queue = OutboxQueue(db: db, clock: () => now);
    final id = await queue.enqueue(
      entity: 'transaction',
      entityId: 't1',
      operation: 'update',
      payload: '{"amount":25000}',
    );

    expect(await queue.pendingCount(), 1);
    final batch = await queue.nextBatch();
    expect(batch.single.id, id);

    await queue.markFailed(id, Exception('network'));
    expect(await queue.pendingCount(), 1);
    expect(await queue.nextBatch(), isEmpty);

    await queue.markDone(id);
    expect(await queue.pendingCount(), 0);
  });
}
