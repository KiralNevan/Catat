import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/analytics/analytics.dart';
import '../../core/auth/bootstrap_controller.dart';
import '../../core/auth/llm_consent.dart';
import '../../core/auth/llm_consent_provider.dart';
import '../../core/config/branding.dart';
import '../../core/sync/sync_providers.dart';
import '../../core/theme/spacing.dart';
import '../../core/widgets/brand.dart';

class PrivacyScreen extends ConsumerStatefulWidget {
  const PrivacyScreen({super.key});

  @override
  ConsumerState<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends ConsumerState<PrivacyScreen> {
  bool _busy = false;

  Future<void> _setConsent(bool granted) async {
    if (_busy) return;
    setState(() => _busy = true);
    await ref.read(bootstrapProvider.notifier).setLlmConsent(granted);
    if (!granted) {
      await ref.read(syncEngineProvider).releaseUnsyncedCaptures();
    }
    await ref
        .read(analyticsProvider)
        .capture('llm_consent_changed', properties: {'granted': granted});
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          granted
              ? 'Kategori otomatis dengan AI aktif.'
              : 'AI dimatikan. Catatan tetap tersimpan di HP.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final consent = ref.watch(llmConsentProvider);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Privasi dan AI')),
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
                      'Aja jagain privasimu',
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text('Kamu yang pegang kendali data kamu.', style: muted),
                  ],
                ),
              ),
              const AjaMascot(pose: AjaPose.thinking, height: 96),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.auto_awesome_outlined),
            title: const Text('Kategori otomatis dengan AI'),
            subtitle: Text(switch (consent) {
              LlmConsent.granted => 'Aktif. Teks catatan dikirim ke AI.',
              LlmConsent.declined => 'Nonaktif. Catatan tetap di HP.',
              LlmConsent.unknown => 'Belum dipilih.',
            }),
            value: consent == LlmConsent.granted,
            onChanged: _busy ? null : _setConsent,
          ),
          if (consent == LlmConsent.granted)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Text(
                'Matikan kapan saja. Catatan yang belum terkirim tidak akan '
                'dikirim ke AI.',
                style: muted,
              ),
            ),
          const Divider(),
          const _Section(
            icon: Icons.upload_outlined,
            title: 'Yang dikirim ke penyedia AI',
            body:
                'Teks catatan (maksimal 500 karakter) beserta nama kategori '
                'dan dompet yang kamu pakai. Teks bisa berisi nominal yang '
                'kamu tulis sendiri.\n\n'
                'Yang tidak dikirim: nama, email, nomor HP, PIN, dan seluruh '
                'riwayat transaksi lain.',
          ),
          const _Section(
            icon: Icons.phone_android_outlined,
            title: 'Yang tetap di HP',
            body:
                'Semua transaksi, dompet, kategori, pengaturan, dan PIN '
                'disimpan di perangkat ini. Nominal rupiah dihitung oleh '
                'aplikasi, bukan oleh AI.',
          ),
          const _Section(
            icon: Icons.schedule_outlined,
            title: 'Penyimpanan dan retensi',
            body:
                'Data akun tersimpan sampai kamu menghapus akun. Server hanya '
                'mencatat metadata operasional tanpa teks atau nominal. '
                'Penyedia AI memproses teks sesuai kebijakan mereka sendiri; '
                'nama penyedia produksi dicantumkan sebelum rilis publik.',
          ),
          const _Section(
            icon: Icons.verified_user_outlined,
            title: 'Hak kamu',
            body:
                'Kamu bisa mencabut izin AI kapan saja, meminta ekspor '
                '(tersedia di V1.2), dan menghapus akun beserta semua data.',
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: () => context.push('/delete-account'),
            style: OutlinedButton.styleFrom(
              foregroundColor: theme.colorScheme.error,
            ),
            icon: const Icon(Icons.delete_forever_outlined),
            label: const Text('Hapus akun dan semua data'),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextButton.icon(
            onPressed: () async {
              final uri = Uri.parse(Branding.privacyUrl);
              final launched = await launchUrl(
                uri,
                mode: LaunchMode.externalApplication,
              );
              if (!launched && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Kebijakan privasi belum bisa dibuka.'),
                  ),
                );
              }
            },
            icon: const Icon(Icons.open_in_new_rounded),
            label: const Text('Buka kebijakan privasi'),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Versi 1.0 • 10 Desember 2026\n'
            'Dokumen ini ditinjau dengan ahli hukum sebelum rilis publik.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: theme.colorScheme.primary),
              const SizedBox(width: AppSpacing.sm),
              Text(title, style: theme.textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            body,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
