import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/app_database.dart';
import '../../core/db/daos/transaction_dao.dart';
import '../../core/sync/sync_providers.dart';
import 'transaction_list_controller.dart';

final transactionHistoryProvider = StreamProvider<List<TransactionWithRefs>>((
  ref,
) {
  final database = ref.watch(databaseProvider);
  return database.transactionDao.watchHistory();
});

final transactionGroupsProvider =
    Provider<AsyncValue<List<TransactionDayGroup>>>((ref) {
      return ref
          .watch(transactionHistoryProvider)
          .whenData(groupTransactionsByDay);
    });

final categoriesProvider = StreamProvider<List<Category>>((ref) {
  final database = ref.watch(databaseProvider);
  return database.categoryDao.watchAll();
});

final walletsProvider = StreamProvider<List<Wallet>>((ref) {
  final database = ref.watch(databaseProvider);
  return database.walletDao.watchAll();
});
