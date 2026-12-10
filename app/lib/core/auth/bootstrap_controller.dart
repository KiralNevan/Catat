import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_providers.dart';
import 'auth_service.dart';
import 'profile.dart';

class BootstrapData {
  const BootstrapData({
    required this.session,
    required this.profile,
    required this.onboardingDone,
    required this.reminderHour,
  });

  final AuthSession session;
  final UserProfile profile;
  final bool onboardingDone;
  final int reminderHour;

  BootstrapData copyWith({
    UserProfile? profile,
    bool? onboardingDone,
    int? reminderHour,
  }) {
    return BootstrapData(
      session: session,
      profile: profile ?? this.profile,
      onboardingDone: onboardingDone ?? this.onboardingDone,
      reminderHour: reminderHour ?? this.reminderHour,
    );
  }
}

class BootstrapController extends AsyncNotifier<BootstrapData> {
  @override
  Future<BootstrapData> build() async {
    final auth = ref.watch(authServiceProvider);
    final profiles = ref.watch(profileRepositoryProvider);
    final store = ref.watch(secureStoreProvider);

    final session = await auth.currentSession() ?? await auth.signInAnonymously();
    final profile = await profiles.ensureProfile(session.userId);
    final onboardingDone = await store.onboardingDone();
    final reminderHour = await store.reminderHour();
    final localTone = await store.localTone();

    return BootstrapData(
      session: session,
      profile: localTone == null
          ? profile
          : profile.copyWith(tone: ProfileTone.fromDb(localTone)),
      onboardingDone: onboardingDone,
      reminderHour: reminderHour,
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
      await ref.read(profileRepositoryProvider).updatePreferences(
            userId: data.session.userId,
            tone: tone,
          );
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
