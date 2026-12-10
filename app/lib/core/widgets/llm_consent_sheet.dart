import 'package:flutter/material.dart';

import '../auth/llm_consent.dart';
import '../theme/spacing.dart';
import 'brand.dart';
import 'glass_card.dart';
import 'primary_button.dart';

/// Menampilkan penjelasan sebelum teks pertama dikirim ke penyedia AI.
/// `null` berarti sheet ditutup tanpa memilih (keputusan belum disimpan).
Future<LlmConsent?> showLlmConsentSheet(BuildContext context) {
  return showModalBottomSheet<LlmConsent>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    builder: (context) => const GlassSheet(child: LlmConsentSheet()),
  );
}

class LlmConsentSheet extends StatelessWidget {
  const LlmConsentSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: AjaMascot(pose: AjaPose.thinking, height: 104)),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Biar kategori otomatis?',
                    style: theme.textTheme.headlineMedium,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                  tooltip: 'Tutup',
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Teks catatanmu dikirim ke penyedia AI untuk menebak kategori. '
              'Nominal dihitung di HP. Kamu bisa mengubahnya kapan saja.',
              style: muted,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Kalau pilih Nanti, catatan tetap tersimpan di HP dan '
              'ditandai perlu dicek. Tidak ada teks yang dikirim ke AI.',
              style: muted,
            ),
            const SizedBox(height: AppSpacing.xl),
            PrimaryButton(
              label: 'Setuju',
              onPressed: () => Navigator.of(context).pop(LlmConsent.granted),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: () => Navigator.of(context).pop(LlmConsent.declined),
              child: const Text('Nanti'),
            ),
          ],
        ),
      ),
    );
  }
}
