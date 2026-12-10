import 'package:catat/core/db/app_database.dart';
import 'package:catat/features/notifications/notification_scheduler.dart';
import 'package:catat/features/notifications/reminder_service.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

class FakeNotificationScheduler implements NotificationScheduler {
  bool permissionResult = true;
  int cancelTodayCalls = 0;
  int cancelAllCalls = 0;
  int scheduleCalls = 0;
  int? lastHour;
  String? lastTone;
  int? lastIntervalDays;
  bool? lastIncludeToday;

  @override
  Future<bool> requestPermission() async => permissionResult;

  @override
  Future<void> scheduleDaily({
    required int hour,
    required String tone,
    int intervalDays = 1,
    bool includeToday = true,
  }) async {
    scheduleCalls++;
    lastHour = hour;
    lastTone = tone;
    lastIntervalDays = intervalDays;
    lastIncludeToday = includeToday;
  }

  @override
  Future<void> cancelToday() async {
    cancelTodayCalls++;
  }

  @override
  Future<void> cancelAll() async {
    cancelAllCalls++;
  }

  @override
  Future<void> rescheduleAfterCapture(DateTime capturedAt) async {}
}

void main() {
  late AppDatabase db;
  late InMemorySecureStore store;
  late FakeNotificationScheduler scheduler;
  late ReminderService service;
  final now = DateTime(2026, 12, 10, 12);

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    store = InMemorySecureStore();
    scheduler = FakeNotificationScheduler();
    service = ReminderService(
      store: store,
      database: db,
      scheduler: scheduler,
      clock: () => now,
    );
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> insertTodayTx() {
    return db.transactionDao.insertTransaction(
      TransactionsCompanion.insert(
        id: 'today',
        clientId: 'today',
        amount: 25000,
        occurredAt: now,
        createdAt: now,
        updatedAt: now,
        status: const Value('confirmed'),
        syncStatus: const Value('synced'),
      ),
    );
  }

  test('reminder mati membatalkan semua jadwal', () async {
    await service.onAppOpen();

    expect(scheduler.cancelAllCalls, 1);
    expect(scheduler.scheduleCalls, 0);
  });

  test('enable meminta izin lalu menjadwalkan', () async {
    expect(await service.enable(), isTrue);
    expect(await store.reminderEnabled(), isTrue);
    expect(scheduler.scheduleCalls, 1);
    expect(scheduler.lastHour, 20);
    expect(scheduler.lastIncludeToday, isTrue);
  });

  test('izin ditolak tidak mengaktifkan reminder', () async {
    scheduler.permissionResult = false;

    expect(await service.enable(), isFalse);
    expect(await store.reminderEnabled(), isFalse);
  });

  test('capture hari ini membatalkan notifikasi hari ini', () async {
    await store.setReminderEnabled(true);
    await insertTodayTx();

    await service.onCapture(now);

    expect(scheduler.cancelTodayCalls, 1);
    expect(scheduler.lastIncludeToday, isFalse);
  });

  test('setelah tiga hari tanpa catat frekuensi jadi dua hari', () async {
    await store.setReminderEnabled(true);
    await store.setReminderStartDate(DateTime(2026, 12, 7));

    await service.onAppOpen();

    expect(scheduler.lastIntervalDays, 2);
  });

  test('capture baru mengembalikan frekuensi harian', () async {
    await store.setReminderEnabled(true);
    await store.setReminderStartDate(DateTime(2026, 12, 1));
    await insertTodayTx();

    await service.onAppOpen();

    expect(scheduler.lastIntervalDays, 1);
    expect(scheduler.lastIncludeToday, isFalse);
  });

  test('ganti jam menyimpan dan menjadwalkan ulang', () async {
    await store.setReminderEnabled(true);
    await service.setHour(19);

    expect(await store.reminderHour(), 19);
    expect(scheduler.lastHour, 19);
  });

  test('cooldown aktif setelah tiga hari tanpa catat', () async {
    await store.setReminderEnabled(true);
    await store.setReminderStartDate(DateTime(2026, 12, 7));

    expect(await service.inCooldown(), isTrue);
  });

  test('cooldown berhenti setelah ada capture', () async {
    await store.setReminderEnabled(true);
    await store.setReminderStartDate(DateTime(2026, 12, 1));
    await insertTodayTx();

    expect(await service.inCooldown(), isFalse);
  });

  test('tone dari store diteruskan ke scheduler', () async {
    await store.setReminderEnabled(true);
    await store.setLocalTone('galak');

    await service.onAppOpen();

    expect(scheduler.lastTone, 'galak');
  });
}
