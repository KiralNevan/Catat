import 'package:drift/drift.dart';

class WalletTransfers extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text().nullable()();
  TextColumn get fromWalletId => text()();
  TextColumn get toWalletId => text()();
  IntColumn get amount => integer()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get occurredAt => dateTime()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();

  @override
  Set<Column> get primaryKey => {id};
}
