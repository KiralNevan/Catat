import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables/pending_captures.dart';

part 'pending_capture_dao.g.dart';

@DriftAccessor(tables: [PendingCaptures])
class PendingCaptureDao extends DatabaseAccessor<AppDatabase>
    with _$PendingCaptureDaoMixin {
  PendingCaptureDao(super.db);

  Future<void> insertCapture(PendingCapturesCompanion entry) {
    return into(pendingCaptures).insert(entry);
  }

  Future<List<PendingCapture>> listReady(DateTime now) {
    final query = select(pendingCaptures)
      ..where(
        (p) =>
            p.status.equals('pending') &
            p.attempts.isSmallerThanValue(5) &
            p.nextAttemptAt.isSmallerOrEqualValue(now),
      )
      ..orderBy([(p) => OrderingTerm.asc(p.createdAt)]);
    return query.get();
  }

  Future<int> markAttempt(
    String clientId,
    String error,
    DateTime now,
  ) async {
    final row = await (select(pendingCaptures)
          ..where((p) => p.clientId.equals(clientId)))
        .getSingleOrNull();
    if (row == null) return 0;

    final attempts = row.attempts + 1;
    final backoffSeconds = switch (attempts) {
      1 => 2,
      2 => 4,
      3 => 8,
      4 => 16,
      _ => 32,
    };
    await (update(pendingCaptures)..where((p) => p.clientId.equals(clientId)))
        .write(
      PendingCapturesCompanion(
        attempts: Value(attempts),
        status: Value(attempts >= 5 ? 'failed' : 'pending'),
        lastError: Value(error),
        nextAttemptAt: Value(now.add(Duration(seconds: backoffSeconds))),
      ),
    );
    return attempts;
  }

  Future<void> deleteCapture(String clientId) {
    return (delete(pendingCaptures)..where((p) => p.clientId.equals(clientId))).go();
  }

  Stream<int> watchReadyCount() {
    final count = pendingCaptures.clientId.count();
    final query = selectOnly(pendingCaptures)
      ..addColumns([count])
      ..where(pendingCaptures.status.equals('pending'));
    return query.watchSingle().map((row) => row.read(count) ?? 0);
  }

  Future<List<PendingCapture>> all() {
    return select(pendingCaptures).get();
  }
}
