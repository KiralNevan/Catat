import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/appearance.dart';
import '../../core/theme/spacing.dart';
import '../../core/widgets/brand.dart';
import '../../core/widgets/glass_card.dart';

class AppearanceScreen extends ConsumerWidget {
  const AppearanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final current = ref.watch(appearanceProvider).value ?? AppAppearance.light;

    return Scaffold(
      appBar: AppBar(title: const Text('Tampilan')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mau tampilannya gimana?',
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Pilih sendiri. Tidak otomatis ikut HP kecuali kamu mau.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const AjaMascot(pose: AjaPose.happy, height: 92),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          GlassCard(
            blur: false,
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: RadioGroup<AppAppearance>(
              groupValue: current,
              onChanged: (value) {
                if (value == null) return;
                ref.read(appearanceProvider.notifier).setAppearance(value);
              },
              child: Column(
                children: [
                  for (final option in AppAppearance.values)
                    RadioListTile<AppAppearance>(
                      value: option,
                      title: Text(option.label),
                      subtitle: Text(option.description),
                      secondary: Icon(option.icon),
                      controlAffinity: ListTileControlAffinity.trailing,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
