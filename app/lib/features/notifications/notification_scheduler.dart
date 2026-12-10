import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import 'reminder_plan.dart';

abstract class NotificationScheduler {
  Future<bool> requestPermission();

  Future<void> scheduleDaily({
    required int hour,
    required String tone,
    int intervalDays = 1,
    bool includeToday = true,
  });

  Future<void> cancelToday();

  Future<void> cancelAll();

  Future<void> rescheduleAfterCapture(DateTime capturedAt);
}

class FlutterNotificationScheduler implements NotificationScheduler {
  FlutterNotificationScheduler({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const _channelId = 'daily_reminder';
  static const _channelName = 'Pengingat harian';

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _plugin.initialize(settings: settings);
    _initialized = true;
  }

  @override
  Future<bool> requestPermission() async {
    try {
      await _ensureInitialized();
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final granted = await android?.requestNotificationsPermission();
      return granted ?? true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> scheduleDaily({
    required int hour,
    required String tone,
    int intervalDays = 1,
    bool includeToday = true,
  }) async {
    try {
      await _ensureInitialized();
      await _plugin.cancelAll();
      final slots = buildReminderSlots(
        now: _clock(),
        hour: hour,
        tone: tone,
        intervalDays: intervalDays,
        includeToday: includeToday,
      );
      for (final slot in slots) {
        await _plugin.zonedSchedule(
          id: slot.id,
          title: slot.title,
          body: slot.body,
          scheduledDate: tz.TZDateTime.from(slot.date, tz.local),
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              _channelId,
              _channelName,
              channelDescription: 'Pengingat mencatat pengeluaran harian',
              importance: Importance.defaultImportance,
              priority: Priority.defaultPriority,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } catch (error) {
      if (kDebugMode) debugPrint('scheduleDaily failed: $error');
    }
  }

  @override
  Future<void> cancelToday() async {
    try {
      await _ensureInitialized();
      await _plugin.cancel(id: reminderIdFor(_clock()));
    } catch (_) {}
  }

  @override
  Future<void> cancelAll() async {
    try {
      await _ensureInitialized();
      await _plugin.cancelAll();
    } catch (_) {}
  }

  @override
  Future<void> rescheduleAfterCapture(DateTime capturedAt) async {
    await cancelToday();
  }
}

final notificationSchedulerProvider = Provider<NotificationScheduler>((ref) {
  return FlutterNotificationScheduler();
});
