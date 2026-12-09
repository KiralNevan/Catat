import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/theme/colors.dart';
import '../../core/theme/spacing.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_banner.dart';
import '../../core/widgets/money_text.dart';
import '../../core/widgets/primary_button.dart';
import 'summary_controller.dart';
import 'summary_queries.dart';

class SummaryScreen extends ConsumerWidget {
  const SummaryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(summaryMonthProvider);
    final timezone = ref.watch(summaryTimezoneProvider);
    final payday = ref.watch(summaryPaydayProvider);
    final summary = ref.watch(summaryProvider);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(summaryProvider);
        await ref.read(summaryProvider.future);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          _MonthSelector(
            month: month,
            timezone: timezone,
            paydayDay: payday,
            onPrevious: () =>
                ref.read(summaryMonthProvider.notifier).previous(),
            onNext: () => ref.read(summaryMonthProvider.notifier).next(),
            onPick: () => _pickMonth(context, ref, month),
          ),
          const SizedBox(height: AppSpacing.lg),
          summary.when(
            loading: () => const SizedBox(
              height: 280,
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, stack) => ErrorBanner(
              message: 'Gagal memuat ringkasan.',
              onRetry: () => ref.invalidate(summaryProvider),
            ),
            data: (data) => data.isEmpty
                ? SizedBox(
                    height: 360,
                    child: EmptyState(
                      icon: Icons.bar_chart_outlined,
                      title: 'Belum ada catatan bulan ini',
                      message:
                          'Mulai catat pengeluaran atau pemasukan, ringkasannya '
                          'muncul di sini.',
                      action: PrimaryButton(
                        label: 'Catat sekarang',
                        onPressed: () => context.go('/capture'),
                      ),
                    ),
                  )
                : _SummaryContent(summary: data),
          ),
        ],
      ),
    );
  }

  Future<void> _pickMonth(
    BuildContext context,
    WidgetRef ref,
    DateTime current,
  ) async {
    final selected = await showDialog<DateTime>(
      context: context,
      builder: (context) => _MonthPickerDialog(initial: current),
    );
    if (selected == null) return;
    ref.read(summaryMonthProvider.notifier).setPeriod(selected);
  }
}

class _MonthSelector extends StatelessWidget {
  const _MonthSelector({
    required this.month,
    required this.timezone,
    required this.paydayDay,
    required this.onPrevious,
    required this.onNext,
    required this.onPick,
  });

  final DateTime month;
  final String timezone;
  final int? paydayDay;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        IconButton(
          onPressed: onPrevious,
          icon: const Icon(Icons.chevron_left),
          tooltip: 'Bulan sebelumnya',
        ),
        Expanded(
          child: InkWell(
            onTap: onPick,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      _periodLabel(month, timezone, paydayDay),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  const Icon(Icons.arrow_drop_down),
                ],
              ),
            ),
          ),
        ),
        IconButton(
          onPressed: onNext,
          icon: const Icon(Icons.chevron_right),
          tooltip: 'Bulan berikutnya',
        ),
      ],
    );
  }
}

String _periodLabel(DateTime month, String timezone, int? paydayDay) {
  final range = monthRangeForPeriod(month, timezone, paydayDay: paydayDay);
  if (paydayDay == null || paydayDay == 1) {
    return DateFormat('MMMM yyyy', 'id_ID').format(range.localStart);
  }
  final end = range.localEnd;
  final lastDay = DateTime(
    end.year,
    end.month,
    end.day,
  ).subtract(const Duration(days: 1));
  return '${DateFormat('d MMM', 'id_ID').format(range.localStart)} – '
      '${DateFormat('d MMM yyyy', 'id_ID').format(lastDay)}';
}

class _SummaryContent extends StatelessWidget {
  const _SummaryContent({required this.summary});

  final MonthlySummary summary;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TotalsCard(summary: summary),
        const SizedBox(height: AppSpacing.xl),
        _CategoryChart(byCategory: summary.byCategory),
        const SizedBox(height: AppSpacing.xl),
        _TopExpenses(items: summary.topExpenses),
      ],
    );
  }
}

class _TotalsCard extends StatelessWidget {
  const _TotalsCard({required this.summary});

  final MonthlySummary summary;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            _AmountRow(
              label: 'Pemasukan',
              amount: summary.income,
              color: AppColors.success,
            ),
            const Divider(height: AppSpacing.xl),
            _AmountRow(
              label: 'Pengeluaran',
              amount: summary.expense,
              color: AppColors.coral,
            ),
            const Divider(height: AppSpacing.xl),
            _AmountRow(
              label: 'Sisa',
              amount: summary.balance,
              color: scheme.primary,
              showSign: true,
            ),
          ],
        ),
      ),
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({
    required this.label,
    required this.amount,
    required this.color,
    this.showSign = false,
  });

  final String label;
  final int amount;
  final Color color;
  final bool showSign;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Text(label, style: theme.textTheme.bodyMedium),
        const Spacer(),
        MoneyText(
          amount,
          showSign: showSign,
          style: theme.textTheme.titleMedium?.copyWith(color: color),
        ),
      ],
    );
  }
}

class _CategoryChart extends StatelessWidget {
  const _CategoryChart({required this.byCategory});

  final List<CategoryTotal> byCategory;

  @override
  Widget build(BuildContext context) {
    if (byCategory.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final maxAmount = byCategory.first.amount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Per kategori', style: theme.textTheme.titleMedium),
        const SizedBox(height: AppSpacing.md),
        for (final item in byCategory) ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              MoneyText(item.amount, style: theme.textTheme.bodyMedium),
            ],
          ),
          const SizedBox(height: 6),
          Semantics(
            label: '${item.name}: ${MoneyText(item.amount).formatted}',
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: maxAmount <= 0 ? 0 : item.amount / maxAmount,
                minHeight: 8,
                backgroundColor: scheme.surfaceContainerHighest,
                color: scheme.primary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}

class _TopExpenses extends StatelessWidget {
  const _TopExpenses({required this.items});

  final List<TopExpense> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('5 pengeluaran terbesar', style: theme.textTheme.titleMedium),
        const SizedBox(height: AppSpacing.sm),
        for (final item in items)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              item.note,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(item.category),
            trailing: MoneyText(
              -item.amount,
              showSign: true,
              style: theme.textTheme.titleMedium,
            ),
          ),
      ],
    );
  }
}

class _MonthPickerDialog extends StatefulWidget {
  const _MonthPickerDialog({required this.initial});

  final DateTime initial;

  @override
  State<_MonthPickerDialog> createState() => _MonthPickerDialogState();
}

class _MonthPickerDialogState extends State<_MonthPickerDialog> {
  late int _year;

  @override
  void initState() {
    super.initState();
    _year = widget.initial.year;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('Pilih bulan'),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: () => setState(() => _year--),
                  icon: const Icon(Icons.chevron_left),
                  tooltip: 'Tahun sebelumnya',
                ),
                Text('$_year', style: theme.textTheme.titleMedium),
                IconButton(
                  onPressed: () => setState(() => _year++),
                  icon: const Icon(Icons.chevron_right),
                  tooltip: 'Tahun berikutnya',
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 2.4,
              children: [
                for (var index = 1; index <= 12; index++)
                  TextButton(
                    onPressed: () =>
                        Navigator.of(context).pop(DateTime(_year, index, 1)),
                    child: Text(
                      DateFormat('MMM', 'id_ID').format(DateTime(_year, index)),
                      style: _isSelected(index)
                          ? TextStyle(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.w700,
                            )
                          : null,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
      ],
    );
  }

  bool _isSelected(int month) {
    return widget.initial.year == _year && widget.initial.month == month;
  }
}
