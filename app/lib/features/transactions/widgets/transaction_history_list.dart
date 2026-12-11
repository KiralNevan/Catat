import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/analytics/analytics.dart';
import '../../../core/db/app_database.dart';
import '../../../core/db/daos/transaction_dao.dart';
import '../../../core/models/finance.dart';
import '../../../core/sync/sync_models.dart';
import '../../../core/sync/sync_providers.dart';
import '../../../core/theme/spacing.dart';
import '../../../core/widgets/brand.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/money_text.dart';
import '../../../core/widgets/transaction_card.dart';
import '../category_learning.dart';
import '../transaction_detail_sheet.dart';
import '../transaction_list_controller.dart';
import '../transaction_providers.dart';
import '../undo_controller.dart';

class TransactionHistoryList extends ConsumerWidget {
  const TransactionHistoryList({
    super.key,
    this.scrollController,
    this.emptyTitle = 'Belum ada transaksi',
    this.emptyMessage = 'Transaksi yang kamu bilang akan muncul di sini.',
    this.hideTodayHeader = false,
  });

  final ScrollController? scrollController;
  final String emptyTitle;
  final String emptyMessage;

  /// Kartu total di layar Catat sudah menampilkan ringkasan hari ini;
  /// header hari ini tidak perlu diulang.
  final bool hideTodayHeader;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final history = ref.watch(transactionHistoryProvider);

    return history.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(
        child: Text(
          'Gagal memuat transaksi.',
          style: theme.textTheme.bodyMedium,
        ),
      ),
      data: (rows) {
        final groups = groupTransactionsByDay(rows);
        if (groups.isEmpty) {
          return EmptyState(
            icon: Icons.edit_note,
            mascot: AjaPose.sleepy,
            title: emptyTitle,
            message: emptyMessage,
          );
        }

        final now = DateTime.now();
        final items = <_HistoryItem>[];
        for (final group in groups) {
          if (!(hideTodayHeader && _isToday(group.day, now))) {
            items.add(_HistoryItem.header(group));
          }
          for (final row in group.items) {
            items.add(_HistoryItem.row(row));
          }
        }

        return RefreshIndicator(
          onRefresh: () => ref.read(syncEngineProvider).sync(),
          child: ListView.builder(
            controller: scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(AppSpacing.lg),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              final group = item.group;
              if (group != null) {
                return Padding(
                  padding: EdgeInsets.only(
                    top: index == 0 ? 0 : AppSpacing.md,
                    bottom: AppSpacing.md,
                  ),
                  child: _DayHeader(group: group, now: now),
                );
              }
              final row = item.row!;
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: _DismissibleRow(
                  row: row,
                  onCandidateSelected: (categoryId) => unawaited(
                    _applyCandidate(context, ref, row.transaction, categoryId),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _applyCandidate(
    BuildContext context,
    WidgetRef ref,
    Transaction transaction,
    String categoryId,
  ) async {
    final now = ref.read(clockProvider)();
    await ref
        .read(databaseProvider)
        .transactionDao
        .updateCategory(transaction.id, categoryId, now);
    await ref.read(analyticsProvider).capture('category_changed');
    unawaited(ref.read(syncEngineProvider).pushEdits());
    if (!context.mounted) return;
    await maybeLearnCategoryRule(
      context: context,
      ref: ref,
      rawText: transaction.rawText,
      note: transaction.note,
      categoryId: categoryId,
      now: now,
    );
  }
}

class _HistoryItem {
  const _HistoryItem.header(this.group) : row = null;
  const _HistoryItem.row(this.row) : group = null;

  final TransactionDayGroup? group;
  final TransactionWithRefs? row;
}

bool _isToday(DateTime day, DateTime now) {
  return day.year == now.year && day.month == now.month && day.day == now.day;
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.group, required this.now});

  final TransactionDayGroup group;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Text(dayLabel(group.day, now), style: theme.textTheme.titleMedium),
        const Spacer(),
        MoneyText(
          group.netTotal,
          showSign: true,
          style: theme.textTheme.titleMedium,
        ),
      ],
    );
  }
}

class _DismissibleRow extends ConsumerWidget {
  const _DismissibleRow({required this.row, required this.onCandidateSelected});

  final TransactionWithRefs row;
  final ValueChanged<String> onCandidateSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final transaction = row.transaction;

    return Dismissible(
      key: ValueKey(transaction.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSpacing.xl),
        decoration: BoxDecoration(
          color: scheme.errorContainer,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Icon(Icons.delete_outline, color: scheme.onErrorContainer),
      ),
      confirmDismiss: (_) {
        unawaited(deleteTransactionWithUndo(context, ref, transaction));
        return Future.value(false);
      },
      child: TransactionCard(
        amount: transaction.amount,
        note: transaction.note ?? transaction.rawText ?? 'Catatan',
        categoryName: row.categoryName,
        occurredAt: transaction.occurredAt,
        status: TransactionStatus.fromDb(transaction.status),
        kind: TransactionKind.fromDb(transaction.kind),
        categoryCandidates: decodeCategoryCandidates(
          transaction.categoryCandidates,
        ),
        onCandidateSelected: onCandidateSelected,
        onTap: () => showTransactionDetailSheet(context, transaction),
      ),
    );
  }
}
