import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/db/app_database.dart';
import '../../core/security/secure_store.dart';
import '../../core/sync/sync_providers.dart';
import 'notification_scheduler.dart';

class ReminderService {
  ReminderService({
    required this.store,
    required this.database,
    required this.scheduler,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final SecureStore store;
  final AppDatabase database;
  final NotificationScheduler scheduler;
  final DateTime Function() _clock;

  Future<void> onAppOpen() async {
    try {
      if (!await store.reminderEnabled()) {
        await scheduler.cancelAll();
        return;
      }

      final now = _clock();
      final today = DateTime(now.year, now.month, now.day);
      final todayRows = await database.transactionDao.inRange(
        today,
        today.add(const Duration(days: 1)),
      );
      final capturedToday = todayRows.isNotEmpty;

      var start = await store.reminderStartDate();
      if (start == null) {
        start = today;
        await store.setReminderStartDate(start);
      }

      final latest = await database.transactionDao.recent(limit: 1);
      final lastCapture = latest.isEmpty
          ? null
          : _dateOnly(latest.first.occurredAt.toLocal());
      final anchor = lastCapture != null && lastCapture.isAfter(start)
          ? lastCapture
          : start;
      final daysWithout = today.difference(anchor).inDays;
      final interval = daysWithout >= 3 ? 2 : 1;

      await scheduler.scheduleDaily(
        hour: await store.reminderHour(),
        tone: await store.localTone() ?? 'santai',
        intervalDays: interval,
        includeToday: !capturedToday,
      );
    } catch (_) {
      // Pengingat tidak boleh mengganggu alur utama.
    }
  }

  Future<void> onCapture(DateTime capturedAt) async {
    try {
      await scheduler.cancelToday();
      await onAppOpen();
    } catch (_) {}
  }

  Future<bool> inCooldown() async {
    try {
      if (!await store.reminderEnabled()) return false;
      final now = _clock();
      final today = DateTime(now.year, now.month, now.day);
      var start = await store.reminderStartDate();
      if (start == null) {
        start = today;
        await store.setReminderStartDate(start);
      }
      final latest = await database.transactionDao.recent(limit: 1);
      final lastCapture = latest.isEmpty
          ? null
          : _dateOnly(latest.first.occurredAt.toLocal());
      final anchor = lastCapture != null && lastCapture.isAfter(start)
          ? lastCapture
          : start;
      return today.difference(anchor).inDays >= 3;
    } catch (_) {
      return false;
    }
  }

  Future<bool> enable() async {
    final granted = await scheduler.requestPermission();
    if (!granted) return false;
    await store.setReminderEnabled(true);
    await onAppOpen();
    return true;
  }

  Future<void> disable() async {
    await store.setReminderEnabled(false);
    await scheduler.cancelAll();
  }

  Future<void> setHour(int hour) async {
    await store.setReminderHour(hour);
    if (await store.reminderEnabled()) {
      await onAppOpen();
    }
  }

  DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);
}

final reminderServiceProvider = Provider<ReminderService>((ref) {
  return ReminderService(
    store: ref.watch(secureStoreProvider),
    database: ref.watch(databaseProvider),
    scheduler: ref.watch(notificationSchedulerProvider),
    clock: ref.watch(clockProvider),
  );
});
