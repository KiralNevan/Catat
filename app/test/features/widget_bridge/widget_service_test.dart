import 'package:catat/core/security/app_lock.dart';
import 'package:catat/core/security/pin_hasher.dart';
import 'package:catat/core/widgets/widget_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

class FakeWidgetBridge implements WidgetBridge {
  final values = <String, String?>{};
  int updates = 0;

  @override
  Future<void> save(String key, String? value) async {
    values[key] = value;
  }

  @override
  Future<void> update() async {
    updates++;
  }
}

void main() {
  late InMemorySecureStore store;
  late InMemoryLockStore lockStore;
  late FakeBiometricAuth biometrics;
  late AppLock appLock;
  late FakeWidgetBridge bridge;
  late WidgetService service;

  setUp(() {
    PinHasher.iterations = 1000;
    store = InMemorySecureStore();
    lockStore = InMemoryLockStore();
    biometrics = FakeBiometricAuth();
    appLock = AppLock(
      store: lockStore,
      biometrics: biometrics,
      clock: () => DateTime.utc(2026, 12, 10, 12),
    );
    bridge = FakeWidgetBridge();
    service = WidgetService(store: store, appLock: appLock, bridge: bridge);
  });

  test('total null tidak menampilkan data sensitif', () async {
    await service.updateTodayTotal(null);

    expect(bridge.values[widgetTotalKey], '');
    expect(bridge.updates, 1);
  });

  test('setting off tidak menampilkan total', () async {
    await service.updateTodayTotal(25000);

    expect(bridge.values[widgetTotalKey], '');
  });

  test('setting on menampilkan total terformat', () async {
    await store.setWidgetShowTotal(true);
    await service.updateTodayTotal(25000);

    expect(bridge.values[widgetTotalKey], 'Rp25.000');
  });

  test('app lock aktif menyembunyikan total', () async {
    await store.setWidgetShowTotal(true);
    await appLock.enableWithPin('123456');
    await service.updateTodayTotal(25000);

    expect(bridge.values[widgetTotalKey], '');
  });

  test('total nol tidak ditampilkan', () async {
    await store.setWidgetShowTotal(true);
    await service.updateTodayTotal(0);

    expect(bridge.values[widgetTotalKey], '');
  });
}
