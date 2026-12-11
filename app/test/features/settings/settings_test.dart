import 'package:catat/core/auth/auth_providers.dart';
import 'package:catat/core/auth/auth_service.dart';
import 'package:catat/core/auth/bootstrap_controller.dart';
import 'package:catat/features/settings/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
  testWidgets('pengaturan tidak lagi memuat akun, dompet, atau kategori', (
    tester,
  ) async {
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

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pengaturan'), findsOneWidget);
    expect(find.text('Akun anonim'), findsNothing);
    expect(find.text('Dompet'), findsNothing);
    expect(find.text('Kategori'), findsNothing);
    await tester.scrollUntilVisible(find.text('Keluar'), 300);
    expect(find.text('Keluar'), findsOneWidget);

    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Keluar'));
    await tester.pumpAndSettle();

    expect(auth.signOutCalls, 1);
  });
}
