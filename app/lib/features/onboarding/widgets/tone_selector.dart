import 'package:flutter/material.dart';

import '../../../core/auth/profile.dart';
import '../../../core/theme/colors.dart';
import '../../../core/theme/glass.dart';
import '../../../core/theme/spacing.dart';

class ToneSelector extends StatelessWidget {
  const ToneSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final ProfileTone selected;
  final ValueChanged<ProfileTone> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        for (final tone in ProfileTone.values) ...[
          Container(
            decoration: BoxDecoration(
              color: tone == selected
                  ? AppColors.lilac.withValues(alpha: 0.16)
                  : Colors.white.withValues(
                      alpha: GlassTokens.isDark(context) ? 0.08 : 0.42,
                    ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: tone == selected
                    ? AppColors.lilac
                    : Colors.white.withValues(
                        alpha: GlassTokens.isDark(context) ? 0.14 : 0.6,
                      ),
                width: tone == selected ? 1.4 : 1,
              ),
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                onTap: () => onChanged(tone),
                borderRadius: BorderRadius.circular(18),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Row(
                    children: [
                      Icon(
                        tone == selected
                            ? Icons.check_circle_rounded
                            : Icons.circle_outlined,
                        color: tone == selected
                            ? AppColors.lilacDeep
                            : scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tone.label,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              tone.description,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (tone != ProfileTone.values.last)
            const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}
