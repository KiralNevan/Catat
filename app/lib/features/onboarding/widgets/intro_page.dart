import 'package:flutter/material.dart';

import '../../../core/theme/spacing.dart';
import '../../../core/widgets/primary_button.dart';

class IntroPage extends StatelessWidget {
  const IntroPage({
    super.key,
    required this.icon,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.onNext,
    this.nextLabel = 'Lanjut',
    this.loading = false,
    this.child,
  });

  final IconData icon;
  final String eyebrow;
  final String title;
  final String subtitle;
  final VoidCallback onNext;
  final String nextLabel;
  final bool loading;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(icon, size: 32, color: theme.colorScheme.onPrimary),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text(
            eyebrow.toUpperCase(),
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.primary,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(title, style: theme.textTheme.displaySmall),
          const SizedBox(height: AppSpacing.md),
          Text(
            subtitle,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (child != null) ...[
            const SizedBox(height: AppSpacing.xl),
            child!,
          ],
          const SizedBox(height: AppSpacing.xxl),
          PrimaryButton(
            label: nextLabel,
            onPressed: onNext,
            loading: loading,
          ),
        ],
      ),
    );
  }
}
