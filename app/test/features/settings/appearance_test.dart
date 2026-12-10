import 'package:catat/core/auth/auth_providers.dart';
import 'package:catat/core/theme/appearance.dart';
import 'package:catat/core/theme/app_theme.dart';
import 'package:catat/features/settings/appearance_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
  test('appearance default terang dan pilihan tersimpan', () async {
    final store = InMemorySecureStore();
    final container = ProviderContainer(
      overrides: [secureStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);

    expect(
      await container.read(appearanceProvider.future),
      AppAppearance.light,
    );

    await container
        .read(appearanceProvider.notifier)
        .setAppearance(AppAppearance.dark);
    expect(await store.appearanceMode(), 'dark');
    expect(container.read(appearanceProvider).value, AppAppearance.dark);

    await container
        .read(appearanceProvider.notifier)
        .setAppearance(AppAppearance.system);
    expect(await store.appearanceMode(), 'system');
  });

  testWidgets('layar tampilan bisa memilih gelap', (tester) async {
    final store = InMemorySecureStore();
    final container = ProviderContainer(
      overrides: [secureStoreProvider.overrideWithValue(store)],
    );
    addTearDown(container.dispose);
    await container.read(appearanceProvider.future);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const AppearanceScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Terang'), findsOneWidget);
    expect(find.text('Gelap'), findsOneWidget);
    await tester.tap(find.text('Gelap'));
    await tester.pumpAndSettle();

    expect(await store.appearanceMode(), 'dark');
    expect(container.read(appearanceProvider).value, AppAppearance.dark);
  });
}
