import 'package:drift/drift.dart';

class Transactions extends Table {
  TextColumn get id => text()();
  TextColumn get clientId => text()();
  IntColumn get itemIndex => integer().withDefault(const Constant(0))();
  TextColumn get userId => text().nullable()();
  TextColumn get walletId => text().nullable()();
  TextColumn get categoryId => text().nullable()();
  TextColumn get kind => text().withDefault(const Constant('expense'))();
  IntColumn get amount => integer()();
  TextColumn get note => text().nullable()();
  TextColumn get rawText => text().nullable()();
  DateTimeColumn get occurredAt => dateTime()();
  TextColumn get status => text().withDefault(const Constant('pending'))();
  TextColumn get source => text().withDefault(const Constant('text'))();
  TextColumn get categoryCandidates => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();
  TextColumn get receiptId => text().nullable()();
  TextColumn get goalId => text().nullable()();
  TextColumn get recurringRuleId => text().nullable()();
  DateTimeColumn get recurringDueDate => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {clientId, itemIndex},
  ];
}
