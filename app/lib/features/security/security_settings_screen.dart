import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/security/app_lock.dart';
import '../../core/theme/spacing.dart';
import '../../core/widgets/widget_service.dart';

class SecuritySettingsScreen extends ConsumerStatefulWidget {
  const SecuritySettingsScreen({super.key});

  @override
  ConsumerState<SecuritySettingsScreen> createState() =>
      _SecuritySettingsScreenState();
}

class _SecuritySettingsScreenState
    extends ConsumerState<SecuritySettingsScreen> {
  bool _loading = true;
  bool _enabled = false;
  bool _biometricsEnabled = false;
  bool _biometricAvailable = false;
  bool _allowScreenshots = false;
  int _timeoutSeconds = 30;

  AppLock get _lock => ref.read(appLockProvider);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final enabled = await _lock.isEnabled();
    final biometrics = await _lock.isBiometricsEnabled();
    final available = await _lock.biometricAvailable();
    final screenshot = await _lock.allowScreenshots();
    final timeout = await _lock.timeoutSeconds();
    if (!mounted) return;
    setState(() {
      _enabled = enabled;
      _biometricsEnabled = biometrics;
      _biometricAvailable = available;
      _allowScreenshots = screenshot;
      _timeoutSeconds = timeout;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Kunci aplikasi')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                if (!_enabled)
                  _EnableCard(onEnable: _enable)
                else ...[
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.pin_outlined),
                    title: const Text('Ubah PIN'),
                    subtitle: const Text('Ganti PIN 6 digit'),
                    onTap: _changePin,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: const Icon(Icons.fingerprint),
                    title: const Text('Biometrik'),
                    subtitle: Text(
                      _biometricAvailable
                          ? 'Buka dengan sidik jari atau wajah'
                          : 'Tidak tersedia di perangkat ini',
                    ),
                    value: _biometricsEnabled && _biometricAvailable,
                    onChanged: _biometricAvailable ? _toggleBiometrics : null,
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.timer_outlined),
                    title: const Text('Kunci setelah'),
                    subtitle: Text(_timeoutLabel(_timeoutSeconds)),
                    onTap: _pickTimeout,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: const Icon(Icons.screenshot_outlined),
                    title: const Text('Izinkan screenshot'),
                    subtitle: const Text(
                      'Saat mati, layar sensitif diblokir dari screenshot.',
                    ),
                    value: _allowScreenshots,
                    onChanged: _toggleScreenshots,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  TextButton.icon(
                    onPressed: _disable,
                    style: TextButton.styleFrom(
                      foregroundColor: theme.colorScheme.error,
                    ),
                    icon: const Icon(Icons.lock_open),
                    label: const Text('Matikan kunci aplikasi'),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'PIN hanya disimpan di perangkat ini dan tidak dikirim ke server.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
    );
  }

  Future<void> _enable() async {
    final result = await showDialog<_PinDialogResult>(
      context: context,
      builder: (context) =>
          const _PinDialog(title: 'Buat PIN', confirmPin: true),
    );
    if (result == null) return;
    await _lock.enableWithPin(result.pin);
    unawaited(ref.read(widgetServiceProvider).refreshToday());
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Kunci aplikasi aktif.')));
  }

  Future<void> _changePin() async {
    final result = await showDialog<_PinDialogResult>(
      context: context,
      builder: (context) => const _PinDialog(
        title: 'Ubah PIN',
        currentPin: true,
        confirmPin: true,
      ),
    );
    if (result == null) return;
    try {
      await _lock.changePin(currentPin: result.currentPin!, newPin: result.pin);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('PIN berhasil diubah.')));
    } on StateError catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _disable() async {
    final result = await showDialog<_PinDialogResult>(
      context: context,
      builder: (context) =>
          const _PinDialog(title: 'Matikan kunci', currentPin: true),
    );
    if (result == null) return;
    if (!await _lock.unlockWithPin(result.currentPin!)) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('PIN salah.')));
      return;
    }
    await _lock.disable();
    unawaited(ref.read(widgetServiceProvider).refreshToday());
    await _load();
  }

  Future<void> _toggleBiometrics(bool value) async {
    try {
      await _lock.setBiometricsEnabled(value);
      await _load();
    } on StateError catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _toggleScreenshots(bool value) async {
    await _lock.setAllowScreenshots(value);
    if (!mounted) return;
    setState(() => _allowScreenshots = value);
  }

  Future<void> _pickTimeout() async {
    final selected = await showDialog<int>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('Kunci setelah'),
        children: [
          for (final option in const [0, 30, 60, 300])
            SimpleDialogOption(
              onPressed: () => Navigator.of(dialogContext).pop(option),
              child: Row(
                children: [
                  Icon(
                    option == _timeoutSeconds
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(_timeoutLabel(option)),
                ],
              ),
            ),
        ],
      ),
    );
    if (selected == null) return;
    await _lock.setTimeoutSeconds(selected);
    if (!mounted) return;
    setState(() => _timeoutSeconds = selected);
  }

  String _timeoutLabel(int seconds) {
    return switch (seconds) {
      0 => 'Langsung',
      30 => '30 detik',
      60 => '1 menit',
      300 => '5 menit',
      _ => '$seconds detik',
    };
  }
}

class _EnableCard extends StatelessWidget {
  const _EnableCard({required this.onEnable});

  final VoidCallback onEnable;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.lock_outline, size: 40),
            const SizedBox(height: AppSpacing.md),
            Text('Lindungi catatanmu', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Minta PIN saat aplikasi dibuka setelah lama ditinggal. '
              'Data tetap tersimpan di HP.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: onEnable,
              child: const Text('Aktifkan PIN'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PinDialogResult {
  const _PinDialogResult({required this.pin, this.currentPin});

  final String pin;
  final String? currentPin;
}

class _PinDialog extends StatefulWidget {
  const _PinDialog({
    required this.title,
    this.currentPin = false,
    this.confirmPin = false,
  });

  final String title;
  final bool currentPin;
  final bool confirmPin;

  @override
  State<_PinDialog> createState() => _PinDialogState();
}

class _PinDialogState extends State<_PinDialog> {
  final _current = TextEditingController();
  final _pin = TextEditingController();
  final _confirm = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _pin.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    final onlyCurrent = widget.currentPin && !widget.confirmPin;
    final pin = onlyCurrent ? _current.text : _pin.text;
    if (pin.length != 6 || !RegExp(r'^\d{6}$').hasMatch(pin)) {
      setState(() => _error = 'PIN harus 6 digit.');
      return;
    }
    if (widget.confirmPin && _confirm.text != pin) {
      setState(() => _error = 'Konfirmasi PIN tidak sama.');
      return;
    }
    Navigator.of(context).pop(
      _PinDialogResult(
        pin: pin,
        currentPin: widget.currentPin ? _current.text : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.currentPin)
              _PinField(controller: _current, label: 'PIN saat ini'),
            if (!widget.currentPin || widget.confirmPin)
              _PinField(
                controller: _pin,
                label: widget.currentPin ? 'PIN baru' : 'PIN',
              ),
            if (widget.confirmPin)
              _PinField(controller: _confirm, label: 'Ulangi PIN'),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Simpan')),
      ],
    );
  }
}

class _PinField extends StatelessWidget {
  const _PinField({required this.controller, required this.label});

  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      obscureText: true,
      maxLength: 6,
      decoration: InputDecoration(labelText: label, counterText: ''),
    );
  }
}
