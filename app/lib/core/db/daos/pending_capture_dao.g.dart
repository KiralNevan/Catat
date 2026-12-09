// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pending_capture_dao.dart';

// ignore_for_file: type=lint
mixin _$PendingCaptureDaoMixin on DatabaseAccessor<AppDatabase> {
  $PendingCapturesTable get pendingCaptures => attachedDatabase.pendingCaptures;
  PendingCaptureDaoManager get managers => PendingCaptureDaoManager(this);
}

class PendingCaptureDaoManager {
  final _$PendingCaptureDaoMixin _db;
  PendingCaptureDaoManager(this._db);
  $$PendingCapturesTableTableManager get pendingCaptures =>
      $$PendingCapturesTableTableManager(
        _db.attachedDatabase,
        _db.pendingCaptures,
      );
}
