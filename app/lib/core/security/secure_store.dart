import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract class SecureStore {
  Future<bool> onboardingDone();

  Future<void> setOnboardingDone(bool value);

  Future<int> reminderHour();

  Future<void> setReminderHour(int hour);

  Future<String?> localTone();

  Future<void> setLocalTone(String? tone);

  Future<bool> upgradePrompted();

  Future<void> setUpgradePrompted(bool value);

  Future<bool> widgetShowTotal();

  Future<void> setWidgetShowTotal(bool value);

  Future<bool> reminderEnabled();

  Future<void> setReminderEnabled(bool value);

  Future<DateTime?> reminderStartDate();

  Future<void> setReminderStartDate(DateTime value);

  Future<String?> llmConsentChoice();

  Future<void> setLlmConsentChoice(String? value);

  Future<bool> glassEffects();

  Future<void> setGlassEffects(bool value);

  Future<String> appearanceMode();

  Future<void> setAppearanceMode(String value);

  Future<void> clear();
}

class FlutterSecureStore implements SecureStore {
  FlutterSecureStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _onboardingKey = 'onboarding_done';
  static const _reminderKey = 'reminder_hour';
  static const _toneKey = 'local_tone';
  static const _upgradeKey = 'upgrade_prompted';
  static const _widgetTotalKey = 'widget_show_total';
  static const _reminderEnabledKey = 'reminder_enabled';
  static const _reminderStartKey = 'reminder_start_date';
  static const _llmConsentKey = 'llm_consent_choice';
  static const _glassEffectsKey = 'glass_effects';
  static const _appearanceKey = 'appearance_mode';

  @override
  Future<bool> onboardingDone() async {
    return (await _storage.read(key: _onboardingKey)) == 'true';
  }

  @override
  Future<void> setOnboardingDone(bool value) {
    return _storage.write(key: _onboardingKey, value: value.toString());
  }

  @override
  Future<int> reminderHour() async {
    final raw = await _storage.read(key: _reminderKey);
    final parsed = int.tryParse(raw ?? '');
    if (parsed == null || parsed < 0 || parsed > 23) return 20;
    return parsed;
  }

  @override
  Future<void> setReminderHour(int hour) {
    return _storage.write(key: _reminderKey, value: hour.toString());
  }

  @override
  Future<String?> localTone() => _storage.read(key: _toneKey);

  @override
  Future<void> setLocalTone(String? tone) {
    if (tone == null) return _storage.delete(key: _toneKey);
    return _storage.write(key: _toneKey, value: tone);
  }

  @override
  Future<bool> upgradePrompted() async {
    return (await _storage.read(key: _upgradeKey)) == 'true';
  }

  @override
  Future<void> setUpgradePrompted(bool value) {
    return _storage.write(key: _upgradeKey, value: value.toString());
  }

  @override
  Future<bool> widgetShowTotal() async {
    return (await _storage.read(key: _widgetTotalKey)) == 'true';
  }

  @override
  Future<void> setWidgetShowTotal(bool value) {
    return _storage.write(key: _widgetTotalKey, value: value.toString());
  }

  @override
  Future<bool> reminderEnabled() async {
    return (await _storage.read(key: _reminderEnabledKey)) == 'true';
  }

  @override
  Future<void> setReminderEnabled(bool value) {
    return _storage.write(key: _reminderEnabledKey, value: value.toString());
  }

  @override
  Future<DateTime?> reminderStartDate() async {
    final raw = await _storage.read(key: _reminderStartKey);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  @override
  Future<void> setReminderStartDate(DateTime value) {
    return _storage.write(
      key: _reminderStartKey,
      value: value.toIso8601String(),
    );
  }

  @override
  Future<bool> glassEffects() async {
    return (await _storage.read(key: _glassEffectsKey)) != 'false';
  }

  @override
  Future<void> setGlassEffects(bool value) {
    return _storage.write(key: _glassEffectsKey, value: value.toString());
  }

  @override
  Future<String> appearanceMode() async {
    return await _storage.read(key: _appearanceKey) ?? 'light';
  }

  @override
  Future<void> setAppearanceMode(String value) {
    return _storage.write(key: _appearanceKey, value: value);
  }

  @override
  Future<String?> llmConsentChoice() => _storage.read(key: _llmConsentKey);

  @override
  Future<void> setLlmConsentChoice(String? value) {
    if (value == null) return _storage.delete(key: _llmConsentKey);
    return _storage.write(key: _llmConsentKey, value: value);
  }

  @override
  Future<void> clear() => _storage.deleteAll();
}
