import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_providers.dart';
import 'auth_service.dart';
import 'llm_consent.dart';
import 'profile.dart';
import 'profile_repository.dart';

class BootstrapData {
  const BootstrapData({
    required this.session,
    required this.profile,
    required this.onboardingDone,
    required this.reminderHour,
    required this.llmConsent,
  });

  final AuthSession session;
  final UserProfile profile;
  final bool onboardingDone;
  final int reminderHour;
  final LlmConsent llmConsent;

  BootstrapData copyWith({
    UserProfile? profile,
    bool? onboardingDone,
    int? reminderHour,
    LlmConsent? llmConsent,
  }) {
    return BootstrapData(
      session: session,
      profile: profile ?? this.profile,
      onboardingDone: onboardingDone ?? this.onboardingDone,
      reminderHour: reminderHour ?? this.reminderHour,
      llmConsent: llmConsent ?? this.llmConsent,
    );
  }
}

class BootstrapController extends AsyncNotifier<BootstrapData> {
  @override
  Future<BootstrapData> build() async {
    final auth = ref.watch(authServiceProvider);
    final profiles = ref.watch(profileRepositoryProvider);
    final store = ref.watch(secureStoreProvider);

    final session =
        await auth.currentSession() ?? await auth.signInAnonymously();
    final profile = await _loadProfile(profiles, session.userId);
    final onboardingDone = await store.onboardingDone();
    final reminderHour = await store.reminderHour();
    final localTone = await store.localTone();
    final localConsent = LlmConsent.fromStorage(await store.llmConsentChoice());
    final llmConsent = localConsent == LlmConsent.unknown
        ? (profile.llmConsentAt != null
              ? LlmConsent.granted
              : LlmConsent.unknown)
        : localConsent;

    if (localConsent == LlmConsent.granted && profile.llmConsentAt == null) {
      // Persetujuan diberikan offline; coba sinkronkan tanpa memblokir start.
      unawaited(_pushConsent(profiles, session.userId, true));
    }

    return BootstrapData(
      session: session,
      profile: localTone == null
          ? profile
          : profile.copyWith(tone: ProfileTone.fromDb(localTone)),
      onboardingDone: onboardingDone,
      reminderHour: reminderHour,
      llmConsent: llmConsent,
    );
  }

  /// Jangan biarkan cold start menggantung kalau server lambat. Profil
  /// default aman: plan free, timezone Jakarta, tone lokal menimpa nanti.
  Future<UserProfile> _loadProfile(
    ProfileRepository profiles,
    String userId,
  ) async {
    try {
      return await profiles
          .ensureProfile(userId)
          .timeout(const Duration(seconds: 2));
    } catch (_) {
      return UserProfile(
        id: userId,
        plan: 'free',
        timezone: 'Asia/Jakarta',
        tone: ProfileTone.santai,
      );
    }
  }

  Future<void> _pushConsent(
    ProfileRepository profiles,
    String userId,
    bool granted,
  ) async {
    try {
      await profiles.updateLlmConsent(userId: userId, granted: granted);
    } catch (_) {
      // Lokal tetap menjadi sumber keputusan sampai server bisa dijangkau.
    }
  }

  Future<void> setLlmConsent(bool granted) async {
    final data = state.value;
    if (data == null) return;

    final consent = granted ? LlmConsent.granted : LlmConsent.declined;
    final store = ref.read(secureStoreProvider);
    await store.setLlmConsentChoice(consent.storageValue);

    state = AsyncData(
      data.copyWith(
        llmConsent: consent,
        profile: data.profile.copyWith(
          llmConsentAt: granted ? DateTime.now() : null,
          clearLlmConsent: !granted,
        ),
      ),
    );

    unawaited(
      _pushConsent(
        ref.read(profileRepositoryProvider),
        data.session.userId,
        granted,
      ),
    );
  }

  Future<void> completeOnboarding({
    required ProfileTone tone,
    required int reminderHour,
  }) async {
    final data = state.value;
    if (data == null) return;

    final store = ref.read(secureStoreProvider);
    await store.setOnboardingDone(true);
    await store.setReminderHour(reminderHour);
    await store.setLocalTone(tone.dbValue);

    try {
      await ref
          .read(profileRepositoryProvider)
          .updatePreferences(userId: data.session.userId, tone: tone);
    } catch (_) {
      // Preferensi lokal sudah aman; server bisa disinkronkan saat online.
    }

    state = AsyncData(
      data.copyWith(
        profile: data.profile.copyWith(tone: tone),
        onboardingDone: true,
        reminderHour: reminderHour,
      ),
    );
  }

  Future<void> signOut() async {
    await ref.read(authServiceProvider).signOut();
    await ref.read(secureStoreProvider).clear();
    ref.invalidateSelf();
  }

  void retry() {
    ref.invalidateSelf();
  }
}

final bootstrapProvider =
    AsyncNotifierProvider<BootstrapController, BootstrapData>(
      BootstrapController.new,
    );
