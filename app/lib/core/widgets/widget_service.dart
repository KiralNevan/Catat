// ignore_for_file: prefer_initializing_formals

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';
import 'package:intl/intl.dart';

import '../auth/auth_providers.dart';
import '../db/app_database.dart';
import '../security/app_lock.dart';
import '../security/secure_store.dart';
import '../sync/sync_providers.dart';

const widgetTotalKey = 'widget_total';
const widgetProviderName = 'CatatWidgetProvider';
const widgetProviderQualifiedName = 'id.kiral.catat.CatatWidgetProvider';

abstract class WidgetBridge {
  Future<void> save(String key, String? value);

  Future<void> update();
}

class HomeWidgetBridge implements WidgetBridge {
  @override
  Future<void> save(String key, String? value) async {
    try {
      await HomeWidget.saveWidgetData<String>(key, value);
    } catch (_) {
      // Plugin tidak tersedia di test/desktop.
    }
  }

  @override
  Future<void> update() async {
    try {
      await HomeWidget.updateWidget(
        name: widgetProviderName,
        qualifiedAndroidName: widgetProviderQualifiedName,
      );
    } catch (_) {
      // Plugin tidak tersedia di test/desktop.
    }
  }
}

class WidgetService {
  WidgetService({
    required SecureStore store,
    required AppLock appLock,
    required WidgetBridge bridge,
    AppDatabase? database,
    DateTime Function()? clock,
  }) : _store = store,
       _appLock = appLock,
       _bridge = bridge,
       _database = database,
       _clock = clock ?? DateTime.now;

  final SecureStore _store;
  final AppLock _appLock;
  final WidgetBridge _bridge;
  final AppDatabase? _database;
  final DateTime Function() _clock;

  static final NumberFormat _money = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp',
    decimalDigits: 0,
  );

  Future<void> updateTodayTotal(int? total) async {
    var show = false;
    try {
      show = await _store.widgetShowTotal();
    } catch (_) {
      show = false;
    }
    var locked = false;
    try {
      locked = await _appLock.isEnabled();
    } catch (_) {
      locked = false;
    }

    final visible = total != null && total > 0 && show && !locked;
    final text = visible ? _money.format(total) : '';
    await _bridge.save(widgetTotalKey, text);
    await _bridge.update();
  }

  Future<void> setShowTotal(bool value) async {
    await _store.setWidgetShowTotal(value);
    await refreshToday();
  }

  Future<void> refreshToday() async {
    final database = _database;
    if (database == null) return;
    try {
      final now = _clock();
      final start = DateTime(now.year, now.month, now.day);
      final rows = await database.transactionDao.inRange(
        start,
        start.add(const Duration(days: 1)),
      );
      final total = rows
          .where((row) => row.kind == 'expense')
          .fold<int>(0, (sum, row) => sum + row.amount);
      await updateTodayTotal(total);
    } catch (_) {
      // Jangan sampai kegagalan widget mengganggu alur capture.
    }
  }
}

final widgetBridgeProvider = Provider<WidgetBridge>(
  (ref) => HomeWidgetBridge(),
);

final widgetServiceProvider = Provider<WidgetService>((ref) {
  return WidgetService(
    store: ref.watch(secureStoreProvider),
    appLock: ref.watch(appLockProvider),
    bridge: ref.watch(widgetBridgeProvider),
    database: ref.watch(databaseProvider),
    clock: ref.watch(clockProvider),
  );
});
