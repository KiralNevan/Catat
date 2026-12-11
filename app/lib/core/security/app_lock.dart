// ignore_for_file: prefer_initializing_formals

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

import '../sync/sync_providers.dart';
import 'pin_hasher.dart';

abstract class LockStore {
  Future<String?> read(String key);

  Future<void> write(String key, String value);

  Future<void> delete(String key);
}

class FlutterLockStore implements LockStore {
  FlutterLockStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) {
    return _storage.write(key: key, value: value);
  }

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

abstract class BiometricAuth {
  Future<bool> isAvailable();

  Future<bool> authenticate();
}

class LocalAuthBiometric implements BiometricAuth {
  LocalAuthBiometric({LocalAuthentication? auth})
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<bool> isAvailable() async {
    try {
      final supported = await _auth.isDeviceSupported();
      final canCheck = await _auth.canCheckBiometrics;
      return supported && canCheck;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> authenticate() async {
    try {
      return await _auth.authenticate(
        localizedReason: 'Buka BilangAja dengan biometrik',
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      return false;
    }
  }
}

class AppLock {
  AppLock({
    required LockStore store,
    required BiometricAuth biometrics,
    DateTime Function()? clock,
  }) : _store = store,
       _biometrics = biometrics,
       _clock = clock ?? DateTime.now;

  final LockStore _store;
  final BiometricAuth _biometrics;
  final DateTime Function() _clock;

  static const _pinKey = 'app_lock_pin';
  static const _biometricsKey = 'app_lock_biometrics';
  static const _attemptsKey = 'app_lock_attempts';
  static const _lockoutKey = 'app_lock_lockout_until';
  static const _timeoutKey = 'app_lock_timeout_seconds';
  static const _screenshotsKey = 'app_lock_allow_screenshots';

  static const maxAttempts = 5;
  static const lockoutDuration = Duration(seconds: 30);

  Future<bool> isEnabled() async {
    return (await _store.read(_pinKey)) != null;
  }

  Future<void> enableWithPin(String pin) async {
    final stored = await PinHasher.create(pin);
    await _store.write(_pinKey, stored);
    await _resetFailures();
  }

  Future<bool> unlockWithPin(String pin) async {
    final stored = await _store.read(_pinKey);
    if (stored == null) return false;
    if ((await lockoutRemaining()) > Duration.zero) return false;

    final ok = await PinHasher.verify(pin, stored);
    if (ok) {
      await _resetFailures();
      return true;
    }

    final current = int.tryParse(await _store.read(_attemptsKey) ?? '0') ?? 0;
    final attempts = current + 1;
    if (attempts >= maxAttempts) {
      await _store.write(
        _lockoutKey,
        _clock().add(lockoutDuration).toIso8601String(),
      );
      await _store.write(_attemptsKey, '0');
    } else {
      await _store.write(_attemptsKey, '$attempts');
    }
    return false;
  }

  Future<Duration> lockoutRemaining() async {
    final raw = await _store.read(_lockoutKey);
    if (raw == null) return Duration.zero;
    final until = DateTime.tryParse(raw);
    if (until == null) return Duration.zero;
    final remaining = until.difference(_clock());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  Future<bool> unlockWithBiometrics() async {
    if (!await isBiometricsEnabled()) return false;
    final ok = await _biometrics.authenticate();
    if (ok) await _resetFailures();
    return ok;
  }

  Future<void> disable() async {
    await _store.delete(_pinKey);
    await _store.delete(_biometricsKey);
    await _store.delete(_attemptsKey);
    await _store.delete(_lockoutKey);
  }

  Future<bool> isBiometricsEnabled() async {
    return (await _store.read(_biometricsKey)) == 'true';
  }

  Future<void> setBiometricsEnabled(bool value) async {
    if (!value) {
      await _store.write(_biometricsKey, 'false');
      return;
    }
    if (!await _biometrics.isAvailable()) {
      throw StateError('Biometrik tidak tersedia.');
    }
    await _store.write(_biometricsKey, 'true');
  }

  Future<bool> biometricAvailable() => _biometrics.isAvailable();

  Future<int> timeoutSeconds() async {
    final raw = int.tryParse(await _store.read(_timeoutKey) ?? '');
    if (raw == null || raw < 0) return 30;
    return raw;
  }

  Future<void> setTimeoutSeconds(int seconds) async {
    final safe = seconds < 0 ? 0 : seconds;
    await _store.write(_timeoutKey, '$safe');
  }

  Future<bool> allowScreenshots() async {
    return (await _store.read(_screenshotsKey)) == 'true';
  }

  Future<void> setAllowScreenshots(bool value) async {
    await _store.write(_screenshotsKey, value.toString());
  }

  Future<void> changePin({
    required String currentPin,
    required String newPin,
  }) async {
    final ok = await unlockWithPin(currentPin);
    if (!ok) throw StateError('PIN saat ini salah.');
    await enableWithPin(newPin);
  }

  Future<void> _resetFailures() async {
    await _store.delete(_attemptsKey);
    await _store.delete(_lockoutKey);
  }
}

final lockStoreProvider = Provider<LockStore>((ref) => FlutterLockStore());

final biometricAuthProvider = Provider<BiometricAuth>(
  (ref) => LocalAuthBiometric(),
);

final appLockProvider = Provider<AppLock>((ref) {
  return AppLock(
    store: ref.watch(lockStoreProvider),
    biometrics: ref.watch(biometricAuthProvider),
    clock: ref.watch(clockProvider),
  );
});
