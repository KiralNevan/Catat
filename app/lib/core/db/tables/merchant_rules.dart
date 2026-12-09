import 'package:drift/drift.dart';

/// Aturan merchant disimpan per pola yang sudah dinormalisasi. Satu perangkat
/// diasumsikan satu akun, jadi pola cukup menjadi primary key lokal.
class MerchantRules extends Table {
  TextColumn get pattern => text()();
  TextColumn get categoryId => text()();
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {pattern};
}
