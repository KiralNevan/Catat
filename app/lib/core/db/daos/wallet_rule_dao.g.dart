// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'wallet_rule_dao.dart';

// ignore_for_file: type=lint
mixin _$WalletRuleDaoMixin on DatabaseAccessor<AppDatabase> {
  $WalletRulesTable get walletRules => attachedDatabase.walletRules;
  WalletRuleDaoManager get managers => WalletRuleDaoManager(this);
}

class WalletRuleDaoManager {
  final _$WalletRuleDaoMixin _db;
  WalletRuleDaoManager(this._db);
  $$WalletRulesTableTableManager get walletRules =>
      $$WalletRulesTableTableManager(_db.attachedDatabase, _db.walletRules);
}
