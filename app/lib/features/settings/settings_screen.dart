import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/auth/bootstrap_controller.dart';
import '../../core/config/branding.dart';
import '../../core/theme/appearance.dart';
import '../../core/theme/glass.dart';
import '../../core/theme/spacing.dart';
import '../../core/widgets/widget_service.dart';
import '../notifications/reminder_service.dart';
import '../onboarding/upgrade_account_sheet.dart';
import 'privacy_tiles.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(bootstrapProvider).value;
    final profile = data?.profile;
    final isAnonymous = data?.session.isAnonymous ?? true;
    final appearance =
        ref.watch(appearanceProvider).value ?? AppAppearance.light;
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Text('Profil', style: theme.textTheme.headlineMedium),
        const SizedBox(height: AppSpacing.md),
        Card(
          margin: EdgeInsets.zero,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.all(AppSpacing.lg),
            leading: CircleAvatar(
              backgroundColor: theme.colorScheme.primaryContainer,
              child: Icon(
                isAnonymous
                    ? Icons.person_outline
                    : Icons.verified_user_outlined,
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
            title: Text(isAnonymous ? 'Akun anonim' : 'Akun tertaut'),
            subtitle: Text(
              isAnonymous
                  ? 'Tautkan supaya data aman kalau ganti HP.'
                  : 'Data bisa dipakai di perangkat lain setelah masuk.',
            ),
            trailing: isAnonymous
                ? TextButton(
                    onPressed: () => showUpgradeAccountSheet(context),
                    child: const Text('Tautkan'),
                  )
                : null,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.record_voice_over_outlined),
          title: const Text('Nada bicara'),
          subtitle: Text(profile?.tone.label ?? 'Memuat…'),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.palette_outlined),
          title: const Text('Tampilan'),
          subtitle: Text(appearance.label),
          onTap: () => context.push('/appearance'),
        ),
        const Divider(),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.category_outlined),
          title: const Text('Kategori'),
          subtitle: const Text('Ubah nama atau hapus kategori'),
          onTap: () => context.push('/categories'),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.account_balance_wallet_outlined),
          title: const Text('Dompet'),
          subtitle: const Text('Kelola dompet dan saldo awal'),
          onTap: () => context.push('/wallets'),
        ),
        const Divider(),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.lock_outline),
          title: const Text('Kunci aplikasi'),
          subtitle: const Text('PIN dan biometrik'),
          onTap: () => context.push('/security'),
        ),
        const PrivacyTile(),
        const _GlassEffectsTile(),
        const _WidgetPrivacyTile(),
        const _ReminderTile(),
        const Divider(),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.logout, color: theme.colorScheme.error),
          title: Text(
            'Keluar',
            style: TextStyle(color: theme.colorScheme.error),
          ),
          onTap: () => _confirmSignOut(context, ref),
        ),
        const DeleteAccountTile(),
        const Divider(),
        const ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.info_outline),
          title: Text('Tentang'),
          subtitle: Text('${Branding.appName} • versi 1.0'),
        ),
      ],
    );
  }

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar?'),
        content: const Text(
          'Data tetap ada di HP. Kamu akan mulai dari onboarding lagi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await ref.read(bootstrapProvider.notifier).signOut();
    }
  }
}

class _GlassEffectsTile extends ConsumerWidget {
  const _GlassEffectsTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(glassEffectsProvider).value ?? true;
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      secondary: const Icon(Icons.blur_on_outlined),
      title: const Text('Efek kaca'),
      subtitle: const Text(
        'Matikan kalau HP terasa lambat. Tampilan tetap lembut.',
      ),
      value: enabled,
      onChanged: (value) =>
          ref.read(glassEffectsProvider.notifier).setEnabled(value),
    );
  }
}

class _ReminderTile extends ConsumerStatefulWidget {
  const _ReminderTile();

  @override
  ConsumerState<_ReminderTile> createState() => _ReminderTileState();
}

class _ReminderTileState extends ConsumerState<_ReminderTile> {
  bool? _enabled;
  bool _cooldown = false;
  int _hour = 20;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final enabled = await ref.read(secureStoreProvider).reminderEnabled();
      final hour = await ref.read(secureStoreProvider).reminderHour();
      final cooldown = await ref.read(reminderServiceProvider).inCooldown();
      if (!mounted) return;
      setState(() {
        _enabled = enabled;
        _hour = hour;
        _cooldown = cooldown;
      });
    } catch (_) {}
  }

  Future<void> _toggle(bool value) async {
    if (_busy) return;
    setState(() => _busy = true);
    final service = ref.read(reminderServiceProvider);
    if (value) {
      final granted = await service.enable();
      if (!mounted) return;
      if (!granted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Izin notifikasi ditolak. Aktifkan di pengaturan HP.',
            ),
          ),
        );
      }
      setState(() {
        _enabled = granted;
        _busy = false;
        _cooldown = false;
      });
      return;
    }

    await service.disable();
    if (!mounted) return;
    setState(() {
      _enabled = false;
      _busy = false;
      _cooldown = false;
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _hour, minute: 0),
      helpText: 'Jam pengingat',
    );
    if (picked == null) return;
    await ref.read(reminderServiceProvider).setHour(picked.hour);
    if (!mounted) return;
    setState(() => _hour = picked.hour);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = _enabled ?? false;
    final time = '${_hour.toString().padLeft(2, '0')}.00';
    return Column(
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          secondary: const Icon(Icons.notifications_active_outlined),
          title: const Text('Pengingat harian'),
          subtitle: Text(enabled ? 'Setiap hari pukul $time' : 'Mati'),
          value: enabled,
          onChanged: _enabled == null || _busy ? null : _toggle,
        ),
        if (enabled)
          ListTile(
            contentPadding: const EdgeInsets.only(left: 56),
            title: const Text('Jam pengingat'),
            subtitle: Text(time),
            trailing: const Icon(Icons.chevron_right),
            onTap: _busy ? null : _pickTime,
          ),
        if (enabled && _cooldown)
          Container(
            margin: const EdgeInsets.only(left: 56, bottom: AppSpacing.sm),
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline, size: 18),
                const SizedBox(width: AppSpacing.sm),
                const Expanded(
                  child: Text(
                    'Pengingat dikurangi otomatis karena 3 hari belum mencatat.',
                  ),
                ),
                TextButton(
                  onPressed: _busy ? null : () => _toggle(false),
                  child: const Text('Matikan'),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _WidgetPrivacyTile extends ConsumerStatefulWidget {
  const _WidgetPrivacyTile();

  @override
  ConsumerState<_WidgetPrivacyTile> createState() => _WidgetPrivacyTileState();
}

class _WidgetPrivacyTileState extends ConsumerState<_WidgetPrivacyTile> {
  bool? _showTotal;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    var value = false;
    try {
      value = await ref.read(secureStoreProvider).widgetShowTotal();
    } catch (_) {}
    if (!mounted) return;
    setState(() => _showTotal = value);
  }

  Future<void> _toggle(bool value) async {
    setState(() => _showTotal = value);
    try {
      await ref.read(widgetServiceProvider).setShowTotal(value);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      secondary: const Icon(Icons.widgets_outlined),
      title: const Text('Tampilkan total di widget'),
      subtitle: const Text(
        'Nominal pengeluaran hari ini. Disembunyikan saat kunci aplikasi aktif.',
      ),
      value: _showTotal ?? false,
      onChanged: _showTotal == null ? null : _toggle,
    );
  }
}
