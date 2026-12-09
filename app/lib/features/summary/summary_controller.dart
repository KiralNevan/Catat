import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/bootstrap_controller.dart';
import '../../core/sync/sync_providers.dart';
import 'summary_queries.dart';

final summaryTimezoneProvider = Provider<String>((ref) {
  final data = ref.watch(bootstrapProvider).asData?.value;
  return data?.profile.timezone ?? 'Asia/Jakarta';
});

final summaryPaydayProvider = Provider<int?>((ref) {
  final data = ref.watch(bootstrapProvider).asData?.value;
  return data?.profile.paydayDay;
});

class SummaryMonthController extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = ref.read(clockProvider)();
    return periodStartMonth(
      now,
      ref.read(summaryTimezoneProvider),
      paydayDay: ref.read(summaryPaydayProvider),
    );
  }

  void previous() {
    state = DateTime(state.year, state.month - 1, 1);
  }

  void next() {
    state = DateTime(state.year, state.month + 1, 1);
  }

  void setPeriod(DateTime periodMonth) {
    state = DateTime(periodMonth.year, periodMonth.month, 1);
  }
}

final summaryMonthProvider = NotifierProvider<SummaryMonthController, DateTime>(
  SummaryMonthController.new,
);

final summaryProvider = FutureProvider.autoDispose<MonthlySummary>((ref) {
  final database = ref.watch(databaseProvider);
  final month = ref.watch(summaryMonthProvider);
  final timezone = ref.watch(summaryTimezoneProvider);
  final paydayDay = ref.watch(summaryPaydayProvider);
  return loadSummary(database, month, timezone: timezone, paydayDay: paydayDay);
});
