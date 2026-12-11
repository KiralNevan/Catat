import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/sync/sync_providers.dart';
import '../../../core/theme/spacing.dart';
import '../../../core/widgets/brand.dart';
import '../../../core/widgets/glass_card.dart';
import '../../../core/widgets/money_text.dart';

class TodayTotalCard extends ConsumerWidget {
  const TodayTotalCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final rows = ref.watch(todayTransactionsProvider).value ?? const [];
    final active = rows.where((row) => row.deletedAt == null).toList();
    final expense = active
        .where((row) => row.kind == 'expense')
        .fold<int>(0, (sum, row) => sum + row.amount);
    final income = active
        .where((row) => row.kind == 'income')
        .fold<int>(0, (sum, row) => sum + row.amount);
    final count = active.length;

    return GlassCard(
      blur: false,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hari ini',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                MoneyText(
                  expense,
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontSize: 38,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  count == 0
                      ? 'Bilang aja, nanti dicatat.'
                      : '$count catatan hari ini',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                if (income > 0) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Icon(
                        Icons.south_west_rounded,
                        size: 14,
                        color: theme.colorScheme.tertiary,
                      ),
                      const SizedBox(width: 4),
                      MoneyText(
                        income,
                        showSign: true,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.tertiary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'masuk',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const AjaMascot(pose: AjaPose.happy, height: 76),
        ],
      ),
    );
  }
}
