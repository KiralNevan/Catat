// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'merchant_rule_dao.dart';

// ignore_for_file: type=lint
mixin _$MerchantRuleDaoMixin on DatabaseAccessor<AppDatabase> {
  $MerchantRulesTable get merchantRules => attachedDatabase.merchantRules;
  MerchantRuleDaoManager get managers => MerchantRuleDaoManager(this);
}

class MerchantRuleDaoManager {
  final _$MerchantRuleDaoMixin _db;
  MerchantRuleDaoManager(this._db);
  $$MerchantRulesTableTableManager get merchantRules =>
      $$MerchantRulesTableTableManager(_db.attachedDatabase, _db.merchantRules);
}
