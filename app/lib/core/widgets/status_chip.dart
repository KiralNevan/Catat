import 'package:flutter/material.dart';

import '../models/finance.dart';
import '../theme/colors.dart';

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final TransactionStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (label, background, foreground) = switch (status) {
      TransactionStatus.pending => (
          'Memproses…',
          scheme.surfaceContainerHighest,
          scheme.onSurfaceVariant,
        ),
      TransactionStatus.confirmed => (
          'Tersimpan',
          AppColors.success.withValues(alpha: 0.12),
          AppColors.success,
        ),
      TransactionStatus.needsReview => (
          'Perlu dicek',
          AppColors.warning.withValues(alpha: 0.14),
          AppColors.warning,
        ),
      TransactionStatus.failed => (
          'Gagal, coba lagi',
          scheme.errorContainer,
          scheme.onErrorContainer,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
