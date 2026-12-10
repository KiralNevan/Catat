import 'package:catat/core/security/app_lock.dart';
import 'package:catat/core/security/pin_hasher.dart';
import 'package:catat/features/security/security_settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
  late InMemoryLockStore store;
  late FakeBiometricAuth biometrics;
  late AppLock appLock;

  setUp(() {
    PinHasher.iterations = 1000;
    store = InMemoryLockStore();
    biometrics = FakeBiometricAuth();
    appLock = AppLock(
      store: store,
      biometrics: biometrics,
      clock: () => DateTime.utc(2026, 12, 10, 12),
    );
  });

  Widget wrap() {
    return ProviderScope(
      overrides: [appLockProvider.overrideWithValue(appLock)],
      child: const MaterialApp(home: SecuritySettingsScreen()),
    );
  }

  testWidgets('aktifkan lalu matikan kunci dengan PIN', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    expect(find.text('Aktifkan PIN'), findsOneWidget);

    await tester.tap(find.text('Aktifkan PIN'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '123456');
    await tester.enterText(fields.at(1), '123456');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
    await tester.pumpAndSettle();

    expect(await appLock.isEnabled(), isTrue);
    expect(find.text('Ubah PIN'), findsOneWidget);
    expect(find.text('Matikan kunci aplikasi'), findsOneWidget);

    await tester.tap(find.text('Matikan kunci aplikasi'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '123456');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
    await tester.pumpAndSettle();

    expect(await appLock.isEnabled(), isFalse);
    expect(find.text('Aktifkan PIN'), findsOneWidget);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });
}
