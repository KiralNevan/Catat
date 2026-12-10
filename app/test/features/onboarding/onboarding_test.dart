import 'package:catat/core/analytics/analytics.dart';
import 'package:catat/core/auth/auth_providers.dart';
import 'package:catat/core/auth/bootstrap_controller.dart';
import 'package:catat/core/auth/profile.dart';
import 'package:catat/features/onboarding/onboarding_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
  testWidgets('onboarding tiga halaman, contoh, tone, dan selesai', (
    tester,
  ) async {
    final auth = FakeAuthService();
    final profiles = TestProfileRepository();
    final store = InMemorySecureStore();
    final analytics = RecordingAnalytics();
    final container = ProviderContainer(
      overrides: [
        authServiceProvider.overrideWithValue(auth),
        profileRepositoryProvider.overrideWithValue(profiles),
        secureStoreProvider.overrideWithValue(store),
        analyticsProvider.overrideWithValue(analytics),
      ],
    );
    addTearDown(container.dispose);

    await container.read(bootstrapProvider.future);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: OnboardingScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bilang aja, nanti aku catat.'), findsOneWidget);
    expect(analytics.events.containsKey('onboarding_started'), isTrue);

    await tester.fling(
      find.byType(PageView),
      const Offset(-600, 0),
      1200,
    );
    await tester.pumpAndSettle();

    expect(find.text('Coba dulu, santai aja.'), findsOneWidget);
    await tester.ensureVisible(find.text('makan siang 25rb'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('makan siang 25rb'));
    await tester.pump();

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller?.text, 'makan siang 25rb');

    await tester.pumpAndSettle();
    await tester.fling(find.byType(PageView), const Offset(-600, 0), 1200);
    await tester.pumpAndSettle();

    expect(find.text('Mau diajak ngomong kayak gimana?'), findsOneWidget);
    await tester.ensureVisible(find.text('Galak'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Galak'));
    await tester.pump();
    await tester.ensureVisible(find.text('Mulai bilang'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mulai bilang'));
    await tester.pumpAndSettle();

    expect(await store.onboardingDone(), isTrue);
    expect(profiles.profile.tone, ProfileTone.galak);
    expect(analytics.events.containsKey('onboarding_completed'), isTrue);
    expect(analytics.events['onboarding_completed']?['tone'], 'galak');
  });
}
