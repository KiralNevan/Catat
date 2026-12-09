import 'package:intl/intl.dart';

import '../../core/db/daos/transaction_dao.dart';

class TransactionDayGroup {
  const TransactionDayGroup({
    required this.day,
    required this.items,
    required this.expenseTotal,
    required this.incomeTotal,
  });

  final DateTime day;
  final List<TransactionWithRefs> items;
  final int expenseTotal;
  final int incomeTotal;

  int get netTotal => incomeTotal - expenseTotal;
}

List<TransactionDayGroup> groupTransactionsByDay(
  Iterable<TransactionWithRefs> rows,
) {
  final map = <DateTime, List<TransactionWithRefs>>{};
  for (final row in rows) {
    final local = row.transaction.occurredAt.toLocal();
    final day = DateTime(local.year, local.month, local.day);
    map.putIfAbsent(day, () => []).add(row);
  }

  final days = map.keys.toList()..sort((a, b) => b.compareTo(a));
  return [
    for (final day in days)
      TransactionDayGroup(
        day: day,
        items: map[day]!
          ..sort(
            (a, b) =>
                b.transaction.occurredAt.compareTo(a.transaction.occurredAt),
          ),
        expenseTotal: map[day]!
            .where((row) => row.transaction.kind == 'expense')
            .fold(0, (sum, row) => sum + row.transaction.amount),
        incomeTotal: map[day]!
            .where((row) => row.transaction.kind == 'income')
            .fold(0, (sum, row) => sum + row.transaction.amount),
      ),
  ];
}

String dayLabel(DateTime day, DateTime now) {
  final localNow = now.toLocal();
  final today = DateTime(localNow.year, localNow.month, localNow.day);
  final yesterday = today.subtract(const Duration(days: 1));

  if (_sameDay(day, today)) return 'Hari ini';
  if (_sameDay(day, yesterday)) return 'Kemarin';
  return DateFormat('EEEE, d MMMM', 'id_ID').format(day);
}

bool _sameDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}
