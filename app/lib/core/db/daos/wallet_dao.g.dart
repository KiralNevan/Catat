// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'wallet_dao.dart';

// ignore_for_file: type=lint
mixin _$WalletDaoMixin on DatabaseAccessor<AppDatabase> {
  $WalletsTable get wallets => attachedDatabase.wallets;
  $TransactionsTable get transactions => attachedDatabase.transactions;
  $WalletTransfersTable get walletTransfers => attachedDatabase.walletTransfers;
  WalletDaoManager get managers => WalletDaoManager(this);
}

class WalletDaoManager {
  final _$WalletDaoMixin _db;
  WalletDaoManager(this._db);
  $$WalletsTableTableManager get wallets =>
      $$WalletsTableTableManager(_db.attachedDatabase, _db.wallets);
  $$TransactionsTableTableManager get transactions =>
      $$TransactionsTableTableManager(_db.attachedDatabase, _db.transactions);
  $$WalletTransfersTableTableManager get walletTransfers =>
      $$WalletTransfersTableTableManager(
        _db.attachedDatabase,
        _db.walletTransfers,
      );
}
