import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/auth/bootstrap_controller.dart';
import 'core/config/branding.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/empty_state.dart';
import 'core/widgets/primary_button.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/security/lock_gate.dart';
import 'features/widget_bridge/deep_link_listener.dart';

class CatatApp extends StatelessWidget {
  const CatatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: Branding.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      locale: _locale,
      supportedLocales: _supportedLocales,
      localizationsDelegates: _localizationsDelegates,
      routerConfig: appRouter,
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

    return bootstrap.when(
      loading: () => const _AppFrame(child: _BootstrapSplash()),
      error: (error, stack) => _AppFrame(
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
          return const DeepLinkListener(child: LockGate(child: CatatApp()));
        }
        return const _AppFrame(child: OnboardingScreen());
      },
    );
  }
}

class _AppFrame extends StatelessWidget {
  const _AppFrame({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: Branding.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      locale: _locale,
      supportedLocales: _supportedLocales,
      localizationsDelegates: _localizationsDelegates,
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
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                Icons.bolt,
                size: 32,
                color: theme.colorScheme.onPrimary,
              ),
            ),
            const SizedBox(height: 16),
            Text('Catat', style: theme.textTheme.headlineMedium),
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
