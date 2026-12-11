import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/auth/bootstrap_controller.dart';
import '../../core/theme/colors.dart';
import '../../core/theme/spacing.dart';
import '../../core/widgets/brand.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_banner.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/money_text.dart';
import '../../core/widgets/primary_button.dart';
import '../onboarding/upgrade_account_sheet.dart';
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
    final cached = ref.watch(summaryCacheProvider);
    final account = ref.watch(bootstrapProvider).value;
    ref.listen(summaryProvider, (previous, next) {
      final data = next.value;
      if (data == null) return;
      final existing = ref.read(summaryCacheProvider);
      if (existing != null &&
          existing.month == month &&
          identical(existing.summary, data)) {
        return;
      }
      ref.read(summaryCacheProvider.notifier).set(month, data);
    });

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(summaryProvider);
        await ref.read(summaryProvider.future);
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          if (account != null) ...[
            _ProfileCard(data: account),
            const SizedBox(height: AppSpacing.lg),
          ],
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
            loading: () => cached != null && cached.month == month
                ? _SummaryContent(summary: cached.summary)
                : const SizedBox(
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
                      mascot: AjaPose.star,
                      title: 'Bulan ini masih lengang',
                      message:
                          'Bilang aja pengeluaranmu, nanti aku rangkum di sini.',
                      action: PrimaryButton(
                        label: 'Bilang sekarang',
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

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.data});

  final BootstrapData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isAnonymous = data.session.isAnonymous;
    return GlassCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      blur: false,
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: AppColors.lilac.withValues(alpha: 0.20),
            child: Icon(
              isAnonymous ? Icons.person_outline : Icons.verified_user_outlined,
              color: AppColors.lilacDeep,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAnonymous ? 'Akun anonim' : 'Akun tertaut',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  isAnonymous
                      ? 'Tautkan supaya data aman kalau ganti HP.'
                      : 'Data bisa dipakai di perangkat lain.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (isAnonymous)
            TextButton(
              onPressed: () => showUpgradeAccountSheet(context),
              child: const Text('Tautkan'),
            )
          else
            Icon(Icons.check_circle_outline, color: scheme.tertiary),
        ],
      ),
    );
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
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final positive = summary.balance >= 0;
    return GlassCard(
      blur: false,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sisa bulan ini',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    MoneyText(
                      summary.balance,
                      showSign: true,
                      style: theme.textTheme.displaySmall?.copyWith(
                        fontSize: 36,
                        color: positive ? scheme.onSurface : scheme.error,
                      ),
                    ),
                  ],
                ),
              ),
              const AjaMascot(pose: AjaPose.star, height: 82),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: _MiniStat(
                  label: 'Masuk',
                  amount: summary.income,
                  color: dark ? AppColors.mint : AppColors.mintDeep,
                  icon: Icons.south_west_rounded,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _MiniStat(
                  label: 'Keluar',
                  amount: summary.expense,
                  color: dark ? AppColors.peach : AppColors.peachDeep,
                  icon: Icons.north_east_rounded,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.amount,
    required this.color,
    required this.icon,
  });

  final String label;
  final int amount;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.32),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 4),
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          MoneyText(
            amount,
            style: theme.textTheme.titleMedium?.copyWith(color: color),
          ),
        ],
      ),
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

    return GlassCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      blur: false,
      child: Column(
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
                  backgroundColor: Colors.white.withValues(alpha: 0.42),
                  color: scheme.secondary,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ],
      ),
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
    return GlassCard(
      blur: false,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Column(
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
      ),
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
