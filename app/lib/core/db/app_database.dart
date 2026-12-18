import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'daos/category_dao.dart';
import 'daos/merchant_rule_dao.dart';
import 'daos/outbox_dao.dart';
import 'daos/pending_capture_dao.dart';
import 'daos/sync_meta_dao.dart';
import 'daos/transaction_dao.dart';
import 'daos/wallet_dao.dart';
import 'daos/wallet_rule_dao.dart';
import 'daos/wallet_transfer_dao.dart';
import 'tables/categories.dart';
import 'tables/merchant_rules.dart';
import 'tables/pending_captures.dart';
import 'tables/sync_meta.dart';
import 'tables/sync_outbox.dart';
import 'tables/transactions.dart';
import 'tables/wallet_rules.dart';
import 'tables/wallet_transfers.dart';
import 'tables/wallets.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Transactions,
    Wallets,
    Categories,
    MerchantRules,
    PendingCaptures,
    SyncMeta,
    SyncOutbox,
    WalletTransfers,
    WalletRules,
  ],
  daos: [
    TransactionDao,
    WalletDao,
    CategoryDao,
    MerchantRuleDao,
    WalletRuleDao,
    PendingCaptureDao,
    SyncMetaDao,
    OutboxDao,
    WalletTransferDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => 5;

  /// Menghapus seluruh data lokal setelah akun dihapus di server.
  /// Urutan mengikuti foreign key: anak dulu, induk belakangan.
  Future<void> wipeAllData() async {
    await batch((batch) {
      batch.deleteAll(merchantRules);
      batch.deleteAll(walletRules);
      batch.deleteAll(walletTransfers);
      batch.deleteAll(transactions);
      batch.deleteAll(pendingCaptures);
      batch.deleteAll(syncOutbox);
      batch.deleteAll(syncMeta);
      batch.deleteAll(categories);
      batch.deleteAll(wallets);
    });
    await customStatement('VACUUM');
  }

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(pendingCaptures, pendingCaptures.source);
      }
      if (from < 3) {
        await m.createTable(merchantRules);
        await m.addColumn(transactions, transactions.categoryCandidates);
      }
      if (from < 4) {
        await m.createTable(walletTransfers);
      }
      if (from < 5) {
        await m.createTable(walletRules);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}

QueryExecutor _openConnection() {
  return LazyDatabase(() async {
    final directory = await getApplicationDocumentsDirectory();
    final file = File(p.join(directory.path, 'catat.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
