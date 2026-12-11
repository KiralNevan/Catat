import 'package:go_router/go_router.dart';

import '../../features/capture/capture_screen.dart';
import '../../features/onboarding/auth_callback_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/security/security_settings_screen.dart';
import '../../features/settings/appearance_screen.dart';
import '../../features/settings/category_management_screen.dart';
import '../../features/settings/delete_account_screen.dart';
import '../../features/settings/privacy_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/shell/main_shell.dart';
import '../../features/summary/summary_screen.dart';
import '../../features/wallets/wallet_list_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/capture',
  redirect: (context, state) {
    final uri = state.uri;
    if (uri.scheme == 'bilangaja') {
      if (uri.host == 'login-callback') return '/login-callback';
      if (uri.host == 'capture') {
        return uri.queryParameters['mode'] == 'voice'
            ? '/capture?mode=voice'
            : '/capture';
      }
    }
    if (state.uri.path == '/login-callback/') return '/login-callback';
    return null;
  },
  routes: [
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => const OnboardingScreen(),
    ),
    GoRoute(
      path: '/login-callback',
      builder: (context, state) => const AuthCallbackScreen(),
    ),
    GoRoute(
      path: '/settings',
      builder: (context, state) => const SettingsScreen(),
    ),
    GoRoute(
      path: '/appearance',
      builder: (context, state) => const AppearanceScreen(),
    ),
    GoRoute(
      path: '/security',
      builder: (context, state) => const SecuritySettingsScreen(),
    ),
    GoRoute(
      path: '/privacy',
      builder: (context, state) => const PrivacyScreen(),
    ),
    GoRoute(
      path: '/delete-account',
      builder: (context, state) => const DeleteAccountScreen(),
    ),
    ShellRoute(
      builder: (context, state, child) => MainShell(child: child),
      routes: [
        GoRoute(
          path: '/capture',
          builder: (context, state) => const CaptureScreen(),
        ),
        GoRoute(
          path: '/summary',
          builder: (context, state) => const SummaryScreen(),
        ),
        GoRoute(
          path: '/wallets',
          builder: (context, state) => const WalletListScreen(),
        ),
        GoRoute(
          path: '/categories',
          builder: (context, state) => const CategoryManagementScreen(),
        ),
      ],
    ),
  ],
);
