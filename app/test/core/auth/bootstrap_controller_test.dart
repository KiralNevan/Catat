import 'package:catat/core/auth/auth_providers.dart';
import 'package:catat/core/auth/auth_service.dart';
import 'package:catat/core/auth/bootstrap_controller.dart';
import 'package:catat/core/auth/profile.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
  test('LocalAuthService membuat sesi anonim lokal dan bisa keluar', () async {
    final auth = LocalAuthService();
    expect(await auth.currentSession(), isNull);

    final session = await auth.signInAnonymously();
    expect(session.userId, 'local-dev-user');
    expect(session.isAnonymous, isTrue);
    expect(await auth.currentSession(), isNotNull);

    await auth.signOut();
    expect(await auth.currentSession(), isNull);
  });

  test('bootstrap membuat sesi anonim dan memuat profil', () async {
    final auth = FakeAuthService();
    final profiles = TestProfileRepository();
    final store = InMemorySecureStore();
    final container = ProviderContainer(
      overrides: [
        authServiceProvider.overrideWithValue(auth),
        profileRepositoryProvider.overrideWithValue(profiles),
        secureStoreProvider.overrideWithValue(store),
      ],
    );
    addTearDown(container.dispose);

    final data = await container.read(bootstrapProvider.future);

    expect(auth.anonymousCalls, 1);
    expect(data.session.userId, 'fake-user');
    expect(data.session.isAnonymous, isTrue);
    expect(data.onboardingDone, isFalse);
    expect(data.profile.tone, ProfileTone.santai);
  });

  test('completeOnboarding menyimpan preferensi dan memperbarui profil', () async {
    final auth = FakeAuthService();
    final profiles = TestProfileRepository();
    final store = InMemorySecureStore();
    final container = ProviderContainer(
      overrides: [
        authServiceProvider.overrideWithValue(auth),
        profileRepositoryProvider.overrideWithValue(profiles),
        secureStoreProvider.overrideWithValue(store),
      ],
    );
    addTearDown(container.dispose);

    await container.read(bootstrapProvider.future);
    await container.read(bootstrapProvider.notifier).completeOnboarding(
          tone: ProfileTone.galak,
          reminderHour: 21,
        );

    final data = container.read(bootstrapProvider).value!;
    expect(data.onboardingDone, isTrue);
    expect(data.reminderHour, 21);
    expect(data.profile.tone, ProfileTone.galak);
    expect(await store.onboardingDone(), isTrue);
    expect(await store.reminderHour(), 21);
    expect(profiles.profile.tone, ProfileTone.galak);
  });

  test('signOut memanggil auth dan membersihkan preferensi lokal', () async {
    final auth = FakeAuthService(
      session: const AuthSession(userId: 'fake-user', isAnonymous: true),
    );
    final store = InMemorySecureStore();
    final container = ProviderContainer(
      overrides: [
        authServiceProvider.overrideWithValue(auth),
        profileRepositoryProvider.overrideWithValue(TestProfileRepository()),
        secureStoreProvider.overrideWithValue(store),
      ],
    );
    addTearDown(container.dispose);

    await container.read(bootstrapProvider.future);
    await container.read(bootstrapProvider.notifier).completeOnboarding(
          tone: ProfileTone.serius,
          reminderHour: 19,
        );
    await container.read(bootstrapProvider.notifier).signOut();

    expect(auth.signOutCalls, 1);
    expect(await store.onboardingDone(), isFalse);
    expect(await store.reminderHour(), 20);
  });
}
