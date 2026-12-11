import 'package:flutter/material.dart';

import '../models/finance.dart';
import '../theme/colors.dart';

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final TransactionStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final (label, background, foreground) = switch (status) {
      TransactionStatus.pending => (
        'Memproses…',
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
      ),
      TransactionStatus.confirmed => (
        'Tersimpan',
        AppColors.mint.withValues(alpha: dark ? 0.18 : 0.20),
        dark ? AppColors.mint : AppColors.mintDeep,
      ),
      TransactionStatus.needsReview => (
        'Perlu dicek',
        AppColors.peach.withValues(alpha: dark ? 0.18 : 0.20),
        dark ? AppColors.peach : AppColors.peachDeep,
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
