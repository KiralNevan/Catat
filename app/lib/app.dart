import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/auth/bootstrap_controller.dart';
import 'core/config/branding.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/appearance.dart';
import 'core/theme/glass.dart';
import 'core/widgets/brand.dart';
import 'core/widgets/empty_state.dart';
import 'core/widgets/gradient_background.dart';
import 'core/widgets/primary_button.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/security/lock_gate.dart';
import 'features/widget_bridge/deep_link_listener.dart';

class CatatApp extends StatelessWidget {
  const CatatApp({super.key, this.themeMode = ThemeMode.light});

  final ThemeMode themeMode;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: Branding.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      locale: _locale,
      supportedLocales: _supportedLocales,
      localizationsDelegates: _localizationsDelegates,
      routerConfig: appRouter,
      builder: (context, child) =>
          GradientBackground(child: child ?? const SizedBox.shrink()),
    );
  }
}

const _locale = Locale('id', 'ID');
const _supportedLocales = [Locale('id', 'ID'), Locale('en', 'US')];
const _localizationsDelegates = GlobalMaterialLocalizations.delegates;

class AppRoot extends ConsumerWidget {
  const AppRoot({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bootstrap = ref.watch(bootstrapProvider);
    final effects = ref.watch(glassEffectsProvider).value ?? true;
    final appearance =
        ref.watch(appearanceProvider).value ?? AppAppearance.light;

    final content = bootstrap.when(
      loading: () => _AppFrame(
        themeMode: appearance.themeMode,
        child: const _BootstrapSplash(),
      ),
      error: (error, stack) => _AppFrame(
        themeMode: appearance.themeMode,
        child: EmptyState(
          icon: Icons.cloud_off_outlined,
          title: 'Gagal menyiapkan akun',
          message: 'Cek koneksi lalu coba lagi. Datamu tetap aman.',
          action: PrimaryButton(
            label: 'Coba lagi',
            onPressed: () => ref.read(bootstrapProvider.notifier).retry(),
          ),
        ),
      ),
      data: (data) {
        if (data.onboardingDone) {
          return DeepLinkListener(
            child: LockGate(child: CatatApp(themeMode: appearance.themeMode)),
          );
        }
        return _AppFrame(
          themeMode: appearance.themeMode,
          child: const OnboardingScreen(),
        );
      },
    );

    return GlassEffectsScope(enabled: effects, child: content);
  }
}

class _AppFrame extends StatelessWidget {
  const _AppFrame({required this.themeMode, required this.child});

  final ThemeMode themeMode;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: Branding.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      locale: _locale,
      supportedLocales: _supportedLocales,
      localizationsDelegates: _localizationsDelegates,
      builder: (context, inner) =>
          GradientBackground(child: inner ?? const SizedBox.shrink()),
      home: child,
    );
  }
}

class _BootstrapSplash extends StatelessWidget {
  const _BootstrapSplash();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AjaMascot(pose: AjaPose.happy, height: 150),
            const SizedBox(height: 8),
            const BrandWordmark(fontSize: 26),
            const SizedBox(height: 8),
            Text(
              Branding.tagline,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2.2),
            ),
          ],
        ),
      ),
    );
  }
}
