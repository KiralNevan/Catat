import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_providers.dart';

enum AppAppearance {
  light,
  dark,
  system;

  String get storageValue => name;

  String get label => switch (this) {
    AppAppearance.light => 'Terang',
    AppAppearance.dark => 'Gelap',
    AppAppearance.system => 'Ikut sistem',
  };

  String get description => switch (this) {
    AppAppearance.light => 'Selalu pakai latar pastel terang.',
    AppAppearance.dark => 'Selalu pakai gradien indigo gelap.',
    AppAppearance.system => 'Mengikuti pengaturan HP.',
  };

  IconData get icon => switch (this) {
    AppAppearance.light => Icons.light_mode_outlined,
    AppAppearance.dark => Icons.dark_mode_outlined,
    AppAppearance.system => Icons.brightness_auto_outlined,
  };

  ThemeMode get themeMode => switch (this) {
    AppAppearance.light => ThemeMode.light,
    AppAppearance.dark => ThemeMode.dark,
    AppAppearance.system => ThemeMode.system,
  };

  static AppAppearance fromStorage(String? value) {
    return switch (value) {
      'dark' => AppAppearance.dark,
      'system' => AppAppearance.system,
      _ => AppAppearance.light,
    };
  }
}

class AppearanceController extends AsyncNotifier<AppAppearance> {
  @override
  Future<AppAppearance> build() async {
    try {
      return AppAppearance.fromStorage(
        await ref.watch(secureStoreProvider).appearanceMode(),
      );
    } catch (_) {
      return AppAppearance.light;
    }
  }

  Future<void> setAppearance(AppAppearance value) async {
    state = AsyncData(value);
    try {
      await ref.read(secureStoreProvider).setAppearanceMode(value.storageValue);
    } catch (_) {}
  }
}

final appearanceProvider =
    AsyncNotifierProvider<AppearanceController, AppAppearance>(
      AppearanceController.new,
    );
