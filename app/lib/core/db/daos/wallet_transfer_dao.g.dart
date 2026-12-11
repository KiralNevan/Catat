// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'wallet_transfer_dao.dart';

// ignore_for_file: type=lint
mixin _$WalletTransferDaoMixin on DatabaseAccessor<AppDatabase> {
  $WalletTransfersTable get walletTransfers => attachedDatabase.walletTransfers;
  WalletTransferDaoManager get managers => WalletTransferDaoManager(this);
}

class WalletTransferDaoManager {
  final _$WalletTransferDaoMixin _db;
  WalletTransferDaoManager(this._db);
  $$WalletTransfersTableTableManager get walletTransfers =>
      $$WalletTransfersTableTableManager(
        _db.attachedDatabase,
        _db.walletTransfers,
      );
}
