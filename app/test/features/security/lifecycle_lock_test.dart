import 'package:catat/core/security/app_lock.dart';
import 'package:catat/core/security/pin_hasher.dart';
import 'package:catat/core/sync/sync_providers.dart';
import 'package:catat/features/security/lock_gate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
  late InMemoryLockStore store;
  late FakeBiometricAuth biometrics;
  late AppLock appLock;
  late DateTime now;

  setUp(() {
    PinHasher.iterations = 1000;
    store = InMemoryLockStore();
    biometrics = FakeBiometricAuth();
    now = DateTime.utc(2026, 12, 10, 12);
    appLock = AppLock(
      store: store,
      biometrics: biometrics,
      clock: () => now,
    );
  });

  Widget wrap() {
    return ProviderScope(
      overrides: [
        appLockProvider.overrideWithValue(appLock),
        clockProvider.overrideWithValue(() => now),
      ],
      child: const LockGate(
        child: MaterialApp(home: Text('APP')),
      ),
    );
  }

  Future<void> pauseAndResume(WidgetTester tester, Duration elapsed) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    now = now.add(elapsed);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
  }

  testWidgets('pause lebih dari timeout mengunci aplikasi', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();
    expect(find.text('APP'), findsOneWidget);

    await appLock.enableWithPin('123456');
    await pauseAndResume(tester, const Duration(seconds: 31));

    expect(find.text('Catat terkunci'), findsOneWidget);
    expect(find.text('APP'), findsNothing);

    await tester.enterText(find.byType(TextField), '123456');
    await tester.pumpAndSettle();
    expect(find.text('APP'), findsOneWidget);
  });

  testWidgets('pause singkat tidak mengunci', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await appLock.enableWithPin('123456');
    await pauseAndResume(tester, const Duration(seconds: 5));

    expect(find.text('APP'), findsOneWidget);
    expect(find.text('Catat terkunci'), findsNothing);
  });

  testWidgets('timeout nol langsung mengunci saat resume', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await appLock.enableWithPin('123456');
    await appLock.setTimeoutSeconds(0);
    await pauseAndResume(tester, Duration.zero);

    expect(find.text('Catat terkunci'), findsOneWidget);
  });

  testWidgets('biometrik berhasil membuka aplikasi', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await appLock.enableWithPin('123456');
    await appLock.setBiometricsEnabled(true);
    await pauseAndResume(tester, const Duration(seconds: 31));

    await tester.tap(find.text('Buka dengan biometrik'));
    await tester.pumpAndSettle();

    expect(find.text('APP'), findsOneWidget);
  });

  testWidgets('biometrik gagal 3 kali kembali ke PIN', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await appLock.enableWithPin('123456');
    await appLock.setBiometricsEnabled(true);
    biometrics.result = false;
    await pauseAndResume(tester, const Duration(seconds: 31));

    for (var index = 0; index < 3; index++) {
      await tester.tap(find.text('Buka dengan biometrik'));
      await tester.pumpAndSettle();
    }

    expect(find.text('Biometrik gagal 3 kali. Pakai PIN.'), findsOneWidget);
    expect(find.text('Buka dengan biometrik'), findsNothing);
  });

  testWidgets('PIN salah menampilkan error dan PIN benar membuka', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await appLock.enableWithPin('123456');
    await pauseAndResume(tester, const Duration(seconds: 31));

    await tester.enterText(find.byType(TextField), '000000');
    await tester.pumpAndSettle();
    expect(find.text('PIN salah. Coba lagi.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '123456');
    await tester.pumpAndSettle();
    expect(find.text('APP'), findsOneWidget);
  });
}
