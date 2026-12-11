import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_providers.dart';
import 'colors.dart';

class GlassTokens {
  GlassTokens._();

  static const double blur = 16;
  static const double cardRadius = 20;
  static const double sheetRadius = 28;

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color fill(BuildContext context) =>
      Colors.white.withValues(alpha: isDark(context) ? 0.09 : 0.45);

  static Color softFill(BuildContext context) =>
      Colors.white.withValues(alpha: isDark(context) ? 0.06 : 0.30);

  static Color border(BuildContext context) =>
      Colors.white.withValues(alpha: isDark(context) ? 0.18 : 0.68);

  static Color shadow(BuildContext context) =>
      AppColors.lilac.withValues(alpha: isDark(context) ? 0.35 : 0.18);

  static Color text(BuildContext context) =>
      isDark(context) ? AppColors.lightText : AppColors.ink;

  static Color textMuted(BuildContext context) =>
      isDark(context) ? AppColors.lightMuted : AppColors.inkMuted;
}

/// Mengatur apakah BackdropFilter dipakai. Saat "mode hemat" aktif,
/// kaca diganti warna semi-solid agar tetap ringan di HP lambat.
class GlassEffectsController extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    try {
      return await ref.watch(secureStoreProvider).glassEffects();
    } catch (_) {
      return true;
    }
  }

  Future<void> setEnabled(bool value) async {
    state = AsyncData(value);
    try {
      await ref.read(secureStoreProvider).setGlassEffects(value);
    } catch (_) {}
  }
}

final glassEffectsProvider =
    AsyncNotifierProvider<GlassEffectsController, bool>(
      GlassEffectsController.new,
    );

class GlassEffectsScope extends InheritedWidget {
  const GlassEffectsScope({
    super.key,
    required this.enabled,
    required super.child,
  });

  final bool enabled;

  static bool of(BuildContext context) {
    return context
            .dependOnInheritedWidgetOfExactType<GlassEffectsScope>()
            ?.enabled ??
        true;
  }

  @override
  bool updateShouldNotify(GlassEffectsScope oldWidget) {
    return enabled != oldWidget.enabled;
  }
}
