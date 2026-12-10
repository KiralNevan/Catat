import 'package:drift/drift.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../core/db/app_database.dart';

void initializeSummaryTimezones() => tzdata.initializeTimeZones();

class DateRange {
  const DateRange({
    required this.startUtc,
    required this.endUtc,
    required this.localStart,
    required this.localEnd,
  });

  final DateTime startUtc;
  final DateTime endUtc;
  final DateTime localStart;
  final DateTime localEnd;
}

class CategoryTotal {
  const CategoryTotal({required this.name, required this.amount});

  final String name;
  final int amount;
}

class TopExpense {
  const TopExpense({
    required this.id,
    required this.amount,
    required this.note,
    required this.category,
  });

  final String id;
  final int amount;
  final String note;
  final String category;
}

class MonthlySummary {
  const MonthlySummary({
    required this.income,
    required this.expense,
    required this.balance,
    required this.byCategory,
    required this.topExpenses,
    required this.range,
  });

  final int income;
  final int expense;
  final int balance;
  final List<CategoryTotal> byCategory;
  final List<TopExpense> topExpenses;
  final DateRange range;

  bool get isEmpty => income == 0 && expense == 0;
}

tz.Location _location(String timezone) {
  try {
    return tz.getLocation(timezone);
  } catch (_) {
    return tz.getLocation('Asia/Jakarta');
  }
}

int _payday(int? paydayDay) => (paydayDay ?? 1).clamp(1, 28).toInt();

/// Periode yang memuat [anchor]. Kalau [paydayDay] diisi, periode dimulai
/// pada tanggal gajian; kalau tidak, mulai tanggal 1.
DateRange monthRange(DateTime anchor, String timezone, {int? paydayDay}) {
  final location = _location(timezone);
  final local = tz.TZDateTime.from(anchor, location);
  final day = _payday(paydayDay);

  var startYear = local.year;
  var startMonth = local.month;
  if (paydayDay != null && local.day < day) {
    startMonth -= 1;
    if (startMonth == 0) {
      startMonth = 12;
      startYear -= 1;
    }
  }

  final start = tz.TZDateTime(location, startYear, startMonth, day);
  final end = tz.TZDateTime(location, start.year, start.month + 1, day);
  return DateRange(
    startUtc: start.toUtc(),
    endUtc: end.toUtc(),
    localStart: start,
    localEnd: end,
  );
}

/// Bulan (tanggal 1) tempat periode yang memuat [anchor] dimulai.
DateTime periodStartMonth(DateTime anchor, String timezone, {int? paydayDay}) {
  final range = monthRange(anchor, timezone, paydayDay: paydayDay);
  return DateTime(range.localStart.year, range.localStart.month, 1);
}

/// Periode untuk bulan yang dipilih di pemilih bulan.
DateRange monthRangeForPeriod(
  DateTime periodMonth,
  String timezone, {
  int? paydayDay,
}) {
  final location = _location(timezone);
  final day = _payday(paydayDay);
  final start = tz.TZDateTime(
    location,
    periodMonth.year,
    periodMonth.month,
    day,
  );
  final end = tz.TZDateTime(
    location,
    periodMonth.year,
    periodMonth.month + 1,
    day,
  );
  return DateRange(
    startUtc: start.toUtc(),
    endUtc: end.toUtc(),
    localStart: start,
    localEnd: end,
  );
}

Future<MonthlySummary> loadSummary(
  AppDatabase db,
  DateTime periodMonth, {
  required String timezone,
  int? paydayDay,
}) async {
  final range = monthRangeForPeriod(
    periodMonth,
    timezone,
    paydayDay: paydayDay,
  );
  final variables = [
    Variable.withDateTime(range.startUtc),
    Variable.withDateTime(range.endUtc),
  ];

  final totals = await db
      .customSelect(
        '''
    SELECT
      COALESCE(SUM(CASE WHEN kind = 'income' THEN amount ELSE 0 END), 0) AS income,
      COALESCE(SUM(CASE WHEN kind = 'expense' THEN amount ELSE 0 END), 0) AS expense
    FROM transactions
    WHERE deleted_at IS NULL
      AND occurred_at >= ?
      AND occurred_at < ?
    ''',
        variables: variables,
        readsFrom: {db.transactions},
      )
      .getSingle();

  final categoryRows = await db
      .customSelect(
        '''
    SELECT COALESCE(c.name, 'Tanpa kategori') AS category, SUM(t.amount) AS total
    FROM transactions t
    LEFT JOIN categories c ON c.id = t.category_id
    WHERE t.deleted_at IS NULL
      AND t.kind = 'expense'
      AND t.occurred_at >= ?
      AND t.occurred_at < ?
    GROUP BY COALESCE(c.name, 'Tanpa kategori')
    ORDER BY total DESC
    ''',
        variables: variables,
        readsFrom: {db.transactions, db.categories},
      )
      .get();

  final topRows = await db
      .customSelect(
        '''
    SELECT t.id, t.amount,
      COALESCE(t.note, t.raw_text, 'Catatan') AS note,
      COALESCE(c.name, 'Tanpa kategori') AS category
    FROM transactions t
    LEFT JOIN categories c ON c.id = t.category_id
    WHERE t.deleted_at IS NULL
      AND t.kind = 'expense'
      AND t.occurred_at >= ?
      AND t.occurred_at < ?
    ORDER BY t.amount DESC, t.occurred_at DESC
    LIMIT 5
    ''',
        variables: variables,
        readsFrom: {db.transactions, db.categories},
      )
      .get();

  final income = totals.read<int>('income');
  final expense = totals.read<int>('expense');

  return MonthlySummary(
    income: income,
    expense: expense,
    balance: income - expense,
    byCategory: [
      for (final row in categoryRows)
        CategoryTotal(
          name: row.read<String>('category'),
          amount: row.read<int>('total'),
        ),
    ],
    topExpenses: [
      for (final row in topRows)
        TopExpense(
          id: row.read<String>('id'),
          amount: row.read<int>('amount'),
          note: row.read<String>('note'),
          category: row.read<String>('category'),
        ),
    ],
    range: range,
  );
}
