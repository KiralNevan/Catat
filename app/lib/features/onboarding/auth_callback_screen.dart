import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/auth/bootstrap_controller.dart';
import '../../core/theme/spacing.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/primary_button.dart';

class AuthCallbackScreen extends ConsumerStatefulWidget {
  const AuthCallbackScreen({super.key});

  @override
  ConsumerState<AuthCallbackScreen> createState() => _AuthCallbackScreenState();
}

class _AuthCallbackScreenState extends ConsumerState<AuthCallbackScreen> {
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_waitForSession());
  }

  Future<void> _waitForSession() async {
    final auth = ref.read(authServiceProvider);
    for (var attempt = 0; attempt < 12; attempt++) {
      final session = await auth.currentSession();
      if (session != null && !session.isAnonymous) {
        ref.invalidate(bootstrapProvider);
        if (mounted) context.go('/settings');
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 400));
    }
    if (mounted) setState(() => _failed = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return Scaffold(
        body: EmptyState(
          icon: Icons.link_off,
          title: 'Belum bisa menautkan akun',
          message:
              'Proses login belum selesai. Coba lagi dari Profil > Tautkan.',
          action: PrimaryButton(
            label: 'Kembali ke Profil',
            onPressed: () => context.go('/settings'),
          ),
        ),
      );
    }

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'Menyelesaikan login…',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Sebentar, akunmu sedang ditautkan.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
