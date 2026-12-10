import 'package:catat/core/security/app_lock.dart';
import 'package:catat/core/security/pin_hasher.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
  late InMemoryLockStore store;
  late FakeBiometricAuth biometrics;
  late AppLock lock;
  var now = DateTime.utc(2026, 12, 10, 12);

  setUp(() {
    PinHasher.iterations = 1000;
    store = InMemoryLockStore();
    biometrics = FakeBiometricAuth();
    now = DateTime.utc(2026, 12, 10, 12);
    lock = AppLock(
      store: store,
      biometrics: biometrics,
      clock: () => now,
    );
  });

  test('aktif, buka dengan PIN, dan nonaktif', () async {
    expect(await lock.isEnabled(), isFalse);

    await lock.enableWithPin('123456');
    expect(await lock.isEnabled(), isTrue);
    expect(store.values['app_lock_pin']!.contains('123456'), isFalse);

    expect(await lock.unlockWithPin('123456'), isTrue);
    expect(await lock.unlockWithPin('000000'), isFalse);

    await lock.disable();
    expect(await lock.isEnabled(), isFalse);
  });

  test('lima PIN salah memicu jeda 30 detik', () async {
    await lock.enableWithPin('123456');
    for (var attempt = 0; attempt < 5; attempt++) {
      expect(await lock.unlockWithPin('000000'), isFalse);
    }

    final remaining = await lock.lockoutRemaining();
    expect(remaining.inSeconds, greaterThan(0));
    expect(await lock.unlockWithPin('123456'), isFalse);

    now = now.add(const Duration(seconds: 31));
    expect(await lock.lockoutRemaining(), Duration.zero);
    expect(await lock.unlockWithPin('123456'), isTrue);
  });

  test('biometrik bisa diaktifkan dan dipakai', () async {
    await lock.enableWithPin('123456');
    await lock.setBiometricsEnabled(true);

    expect(await lock.isBiometricsEnabled(), isTrue);
    expect(await lock.unlockWithBiometrics(), isTrue);
    expect(biometrics.calls, 1);

    biometrics.result = false;
    expect(await lock.unlockWithBiometrics(), isFalse);
  });

  test('biometrik tidak tersedia ditolak', () async {
    biometrics.available = false;
    await lock.enableWithPin('123456');

    expect(
      () => lock.setBiometricsEnabled(true),
      throwsA(isA<StateError>()),
    );
  });

  test('timeout dan izin screenshot tersimpan', () async {
    expect(await lock.timeoutSeconds(), 30);
    expect(await lock.allowScreenshots(), isFalse);

    await lock.setTimeoutSeconds(0);
    await lock.setAllowScreenshots(true);

    expect(await lock.timeoutSeconds(), 0);
    expect(await lock.allowScreenshots(), isTrue);
  });

  test('ganti PIN membutuhkan PIN lama', () async {
    await lock.enableWithPin('123456');

    expect(
      () => lock.changePin(currentPin: '000000', newPin: '654321'),
      throwsA(isA<StateError>()),
    );
    await lock.changePin(currentPin: '123456', newPin: '654321');

    expect(await lock.unlockWithPin('123456'), isFalse);
    expect(await lock.unlockWithPin('654321'), isTrue);
  });
}
