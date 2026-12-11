import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/security/app_lock.dart';
import '../../core/security/secure_screen.dart';
import '../../core/theme/spacing.dart';
import '../../core/widgets/primary_button.dart';

class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key, required this.onUnlocked});

  final VoidCallback onUnlocked;

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  final _pin = TextEditingController();
  Timer? _timer;
  Duration _lockout = Duration.zero;
  String? _error;
  bool _busy = false;
  bool _biometricsEnabled = false;
  bool _biometricAvailable = false;
  int _biometricFailures = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final appLock = ref.read(appLockProvider);
    final enabled = await appLock.isBiometricsEnabled();
    final available = await appLock.biometricAvailable();
    final lockout = await appLock.lockoutRemaining();
    if (!mounted) return;
    setState(() {
      _biometricsEnabled = enabled;
      _biometricAvailable = available;
      _lockout = lockout;
    });
    if (lockout > Duration.zero) _startTimer();
  }

  Future<void> _unlockPin() async {
    if (_busy || _lockout > Duration.zero) return;
    final pin = _pin.text;
    if (pin.length != 6) {
      setState(() => _error = 'PIN harus 6 digit.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    final appLock = ref.read(appLockProvider);
    final ok = await appLock.unlockWithPin(pin);
    if (!mounted) return;

    if (ok) {
      widget.onUnlocked();
      return;
    }

    final lockout = await appLock.lockoutRemaining();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _lockout = lockout;
      _error = lockout > Duration.zero
          ? 'Terlalu banyak percobaan. Tunggu sebentar.'
          : 'PIN salah. Coba lagi.';
      _pin.clear();
    });
    if (lockout > Duration.zero) _startTimer();
  }

  Future<void> _unlockBiometrics() async {
    if (_busy || _lockout > Duration.zero) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final ok = await ref.read(appLockProvider).unlockWithBiometrics();
    if (!mounted) return;
    if (ok) {
      widget.onUnlocked();
      return;
    }

    _biometricFailures++;
    setState(() {
      _busy = false;
      if (_biometricFailures >= 3) {
        _error = 'Biometrik gagal 3 kali. Pakai PIN.';
      } else {
        _error = 'Biometrik tidak dikenali. Coba lagi atau pakai PIN.';
      }
    });
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      final remaining = await ref.read(appLockProvider).lockoutRemaining();
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _lockout = remaining);
      if (remaining == Duration.zero) {
        timer.cancel();
        setState(() => _error = null);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final lockedOut = _lockout > Duration.zero;
    final showBiometrics =
        _biometricsEnabled && _biometricAvailable && _biometricFailures < 3;

    return SecureScreenScope(
      enabled: true,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Icon(
                      Icons.lock_outline,
                      size: 32,
                      color: scheme.onPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'BilangAja terkunci',
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Masukkan PIN untuk membuka catatanmu.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  TextField(
                    controller: _pin,
                    enabled: !_busy && !lockedOut,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    maxLength: 6,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      letterSpacing: 8,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'PIN',
                      counterText: '',
                    ),
                    onChanged: (value) {
                      if (value.length == 6 && !_busy && !lockedOut) {
                        unawaited(_unlockPin());
                      }
                    },
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.error,
                      ),
                    ),
                  ],
                  if (lockedOut) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Coba lagi dalam ${_lockout.inSeconds} detik.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  PrimaryButton(
                    label: 'Buka',
                    loading: _busy,
                    onPressed: lockedOut ? null : _unlockPin,
                  ),
                  if (showBiometrics) ...[
                    const SizedBox(height: AppSpacing.md),
                    OutlinedButton.icon(
                      onPressed: lockedOut ? null : _unlockBiometrics,
                      icon: const Icon(Icons.fingerprint),
                      label: const Text('Buka dengan biometrik'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
