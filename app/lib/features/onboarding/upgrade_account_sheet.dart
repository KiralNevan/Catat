import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/analytics/analytics.dart';
import '../../core/auth/auth_providers.dart';
import '../../core/theme/spacing.dart';
import '../../core/widgets/primary_button.dart';
import 'upgrade_controller.dart';

Future<void> showUpgradeAccountSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => const UpgradeAccountSheet(),
  );
}

Future<void> maybeShowUpgradeSheet(
  BuildContext context,
  WidgetRef ref, {
  required int transactionCount,
}) async {
  if (transactionCount < 3) return;

  final store = ref.read(secureStoreProvider);
  if (await store.upgradePrompted()) return;
  await store.setUpgradePrompted(true);

  if (!context.mounted) return;
  await showUpgradeAccountSheet(context);
}

class UpgradeAccountSheet extends ConsumerStatefulWidget {
  const UpgradeAccountSheet({super.key});

  @override
  ConsumerState<UpgradeAccountSheet> createState() =>
      _UpgradeAccountSheetState();
}

class _UpgradeAccountSheetState extends ConsumerState<UpgradeAccountSheet> {
  late final UpgradeController _controller;
  late final TextEditingController _email;

  @override
  void initState() {
    super.initState();
    _controller = UpgradeController(
      auth: ref.read(authServiceProvider),
      analytics: ref.read(analyticsProvider),
    )..addListener(_refresh);
    _email = TextEditingController();
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_refresh)
      ..dispose();
    _email.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _titleFor(_controller.step),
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
              ..._contentFor(context),
            ],
          ),
        ),
      ),
    );
  }

  String _titleFor(UpgradeStep step) {
    return switch (step) {
      UpgradeStep.choice => 'Simpan datamu?',
      UpgradeStep.emailSent => 'Cek email kamu',
      UpgradeStep.browserOpened => 'Lanjutkan di browser',
      UpgradeStep.done => 'Akun tertaut',
    };
  }

  List<Widget> _contentFor(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    return switch (_controller.step) {
      UpgradeStep.choice => [
          Text(
            'Akun anonim gampang hilang kalau HP ganti. Tautkan sekarang, '
            'data di HP tetap aman.',
            style: muted,
          ),
          const SizedBox(height: AppSpacing.xl),
          PrimaryButton(
            label: 'Lanjutkan dengan Google',
            icon: Icons.login,
            loading: _controller.busy,
            onPressed: _controller.continueWithGoogle,
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              const Expanded(child: Divider()),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                child: Text('atau', style: muted),
              ),
              const Expanded(child: Divider()),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            enabled: !_controller.busy,
            onChanged: _controller.setEmail,
            decoration: const InputDecoration(
              labelText: 'Email',
              hintText: 'nama@email.com',
              prefixIcon: Icon(Icons.mail_outline),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          PrimaryButton(
            label: 'Tautkan email',
            loading: _controller.busy,
            onPressed: _controller.linkEmail,
          ),
          if (_controller.error != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              _controller.error!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          TextButton(
            onPressed: _controller.busy
                ? null
                : () => Navigator.of(context).pop(),
            child: const Text('Nanti'),
          ),
        ],
      UpgradeStep.emailSent => [
          Icon(
            Icons.mark_email_read_outlined,
            size: 48,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Kami mengirim tautan konfirmasi ke ${_controller.email}. '
            'Klik tautan itu, lalu kembali ke sini.',
            style: muted,
          ),
          const SizedBox(height: AppSpacing.xl),
          PrimaryButton(
            label: 'Sudah konfirmasi? Cek status',
            loading: _controller.busy,
            onPressed: _controller.refreshStatus,
          ),
          if (_controller.error != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              _controller.error!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Tutup'),
          ),
        ],
      UpgradeStep.browserOpened => [
          Icon(
            Icons.open_in_browser,
            size: 48,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Selesaikan proses di browser, lalu kembali ke aplikasi. '
            'Kalau belum berubah, buka Profil > Tautkan akun.',
            style: muted,
          ),
          const SizedBox(height: AppSpacing.xl),
          PrimaryButton(
            label: 'Tutup',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      UpgradeStep.done => [
          Icon(
            Icons.check_circle_outline,
            size: 48,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Akunmu sudah tertaut. Data anonim tetap ada dan bisa dipakai '
            'di perangkat lain setelah masuk.',
            style: muted,
          ),
          const SizedBox(height: AppSpacing.xl),
          PrimaryButton(
            label: 'Selesai',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
    };
  }
}
