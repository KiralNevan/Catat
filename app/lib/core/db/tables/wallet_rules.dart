import 'package:drift/drift.dart';

/// Aturan dompet dipelajari dari koreksi user: pattern -> wallet. Satu
/// perangkat diasumsikan satu akun, jadi pattern cukup primary key lokal.
class WalletRules extends Table {
  TextColumn get pattern => text()();
  TextColumn get walletId => text()();
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {pattern};
}
