import 'package:flutter/material.dart';

import '../../../core/theme/spacing.dart';
import '../../../core/widgets/brand.dart';
import '../../../core/widgets/primary_button.dart';

class IntroPage extends StatelessWidget {
  const IntroPage({
    super.key,
    this.mascot = AjaPose.wave,
    required this.title,
    required this.subtitle,
    required this.onNext,
    this.nextLabel = 'Lanjut',
    this.loading = false,
    this.child,
  });

  final AjaPose mascot;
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
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.sm,
        AppSpacing.xl,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(child: AjaMascot(pose: mascot, height: 168)),
          const SizedBox(height: AppSpacing.lg),
          Text(title, style: theme.textTheme.displaySmall),
          const SizedBox(height: AppSpacing.md),
          Text(
            subtitle,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (child != null) ...[const SizedBox(height: AppSpacing.xl), child!],
          const SizedBox(height: AppSpacing.xxl),
          SizedBox(
            width: double.infinity,
            child: PrimaryButton(
              label: nextLabel,
              onPressed: onNext,
              loading: loading,
            ),
          ),
        ],
      ),
    );
  }
}
