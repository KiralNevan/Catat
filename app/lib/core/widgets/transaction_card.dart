import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/finance.dart';
import '../sync/sync_models.dart';
import '../theme/colors.dart';
import '../theme/glass.dart';
import '../theme/spacing.dart';
import 'money_text.dart';
import 'status_chip.dart';

class TransactionCard extends StatelessWidget {
  const TransactionCard({
    super.key,
    required this.amount,
    required this.note,
    required this.occurredAt,
    required this.status,
    this.categoryName,
    this.kind = TransactionKind.expense,
    this.onTap,
    this.categoryCandidates = const [],
    this.onCandidateSelected,
  });

  final int amount;
  final String note;
  final String? categoryName;
  final DateTime occurredAt;
  final TransactionStatus status;
  final TransactionKind kind;
  final VoidCallback? onTap;
  final List<CategoryCandidate> categoryCandidates;
  final ValueChanged<String>? onCandidateSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final isExpense = kind == TransactionKind.expense;
    final expenseColor = dark ? AppColors.lilacMist : AppColors.lilacDeep;
    final incomeColor = dark ? AppColors.mint : AppColors.mintDeep;
    final initial = (categoryName == null || categoryName!.trim().isEmpty)
        ? '?'
        : categoryName!.trim().characters.first.toUpperCase();
    final time = DateFormat('HH.mm').format(occurredAt.toLocal());

    return Container(
      decoration: BoxDecoration(
        color: GlassTokens.softFill(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: GlassTokens.border(context)),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: isExpense
                          ? AppColors.lilac.withValues(alpha: 0.20)
                          : AppColors.mint.withValues(alpha: 0.24),
                      child: Text(
                        initial,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: isExpense ? expenseColor : incomeColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            note,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${categoryName ?? 'Tanpa kategori'} • $time',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        MoneyText(
                          isExpense ? -amount : amount,
                          showSign: true,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: isExpense ? scheme.onSurface : incomeColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        StatusChip(status: status),
                      ],
                    ),
                  ],
                ),
                if (status == TransactionStatus.needsReview &&
                    categoryCandidates.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final candidate in categoryCandidates)
                        ActionChip(
                          label: Text(candidate.name),
                          onPressed: onCandidateSelected == null
                              ? null
                              : () => onCandidateSelected!(candidate.id),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
