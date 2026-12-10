import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/sync/sync_providers.dart';
import '../../core/theme/spacing.dart';
import '../../core/widgets/brand.dart';
import '../../core/widgets/glass_card.dart';
import '../../core/widgets/widget_service.dart';
import '../notifications/reminder_service.dart';

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(syncEngineProvider).sync());
      unawaited(ref.read(widgetServiceProvider).refreshToday());
      unawaited(ref.read(reminderServiceProvider).onAppOpen());
    });
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    final isSummary = location.startsWith('/summary');
    final selectedIndex = isSummary ? 1 : 0;

    return Scaffold(
      appBar: AppBar(
        title: isSummary
            ? const Text('Ringkasan')
            : const BrandWordmark(fontSize: 20),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.md),
            child: IconButton(
              onPressed: () => context.go('/settings'),
              icon: const Icon(Icons.person_outline),
              tooltip: 'Profil',
            ),
          ),
        ],
      ),
      body: widget.child,
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        child: GlassCard(
          radius: 24,
          child: NavigationBar(
            backgroundColor: Colors.transparent,
            selectedIndex: selectedIndex,
            onDestinationSelected: (index) {
              context.go(index == 0 ? '/capture' : '/summary');
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.add_circle_outline),
                selectedIcon: Icon(Icons.add_circle),
                label: 'Bilang',
              ),
              NavigationDestination(
                icon: Icon(Icons.bar_chart_outlined),
                selectedIcon: Icon(Icons.bar_chart),
                label: 'Ringkasan',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
