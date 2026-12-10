import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/branding.dart';
import '../../core/security/app_lock.dart';
import '../../core/security/secure_screen.dart';
import '../../core/sync/sync_providers.dart';
import '../../core/theme/app_theme.dart';
import 'lock_screen.dart';

class LockGate extends ConsumerStatefulWidget {
  const LockGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<LockGate> createState() => _LockGateState();
}

class _LockGateState extends ConsumerState<LockGate>
    with WidgetsBindingObserver {
  bool? _locked;
  DateTime? _pausedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_init());
  }

  Future<void> _init() async {
    final enabled = await ref.read(appLockProvider).isEnabled();
    if (!mounted) return;
    setState(() => _locked = enabled);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _pausedAt = ref.read(clockProvider)();
      unawaited(_secureOnPause());
      return;
    }
    if (state == AppLifecycleState.resumed) {
      unawaited(_handleResume());
    }
  }

  Future<void> _secureOnPause() async {
    final appLock = ref.read(appLockProvider);
    if (!await appLock.isEnabled()) return;
    if (await appLock.allowScreenshots()) return;
    await SecureScreen.setEnabled(true);
  }

  Future<void> _handleResume() async {
    final pausedAt = _pausedAt;
    _pausedAt = null;
    if (pausedAt == null) return;

    final appLock = ref.read(appLockProvider);
    if (!await appLock.isEnabled()) {
      await SecureScreen.setEnabled(false);
      return;
    }

    final timeout = await appLock.timeoutSeconds();
    final elapsed = ref.read(clockProvider)().difference(pausedAt);
    if (elapsed >= Duration(seconds: timeout)) {
      if (mounted) setState(() => _locked = true);
      return;
    }

    if (!await appLock.allowScreenshots()) {
      await SecureScreen.setEnabled(false);
    }
  }

  void _onUnlocked() {
    setState(() => _locked = false);
    unawaited(SecureScreen.setEnabled(false));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(SecureScreen.setEnabled(false));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_locked == null) {
      return _frame(
        const Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }
    if (_locked!) {
      return _frame(LockScreen(onUnlocked: _onUnlocked));
    }
    return widget.child;
  }

  Widget _frame(Widget child) {
    return MaterialApp(
      title: Branding.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      locale: const Locale('id', 'ID'),
      supportedLocales: const [Locale('id', 'ID'), Locale('en', 'US')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: child,
    );
  }
}
