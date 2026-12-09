import 'package:flutter/material.dart';

import '../../core/models/finance.dart';
import '../../core/theme/spacing.dart';
import '../../core/widgets/transaction_card.dart';

class CaptureScreen extends StatelessWidget {
  const CaptureScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Text(
            'Halo!',
            style: theme.textTheme.headlineMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Fondasi klien siap. Layar catat sungguhan akan diisi di fitur F1.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          TransactionCard(
            amount: 25000,
            note: 'Contoh kartu transaksi',
            categoryName: 'Makanan',
            status: TransactionStatus.confirmed,
            kind: TransactionKind.expense,
            occurredAt: DateTime(2026, 12, 9, 12, 30),
          ),
          const SizedBox(height: AppSpacing.xl),
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              'Widget, parser, database, dan sync sudah disiapkan sebagai fondasi. '
              'Berikutnya: input teks, optimistik card, dan endpoint parse.',
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
