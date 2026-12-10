import 'package:flutter/material.dart';

import '../../../core/auth/profile.dart';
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
          Material(
            color: tone == selected
                ? scheme.primaryContainer
                : scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              onTap: () => onChanged(tone),
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Row(
                  children: [
                    Icon(
                      tone == selected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: tone == selected
                          ? scheme.primary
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
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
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
