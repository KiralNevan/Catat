import 'package:catat/features/notifications/reminder_plan.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 10, 12);

  test('jadwal 20.00 membuat tujuh notifikasi dan copy sesuai tone', () {
    final slots = buildReminderSlots(now: now, hour: 20, tone: 'santai');

    expect(slots, hasLength(7));
    expect(slots.first.date, DateTime(2026, 12, 10, 20));
    expect(slots.last.date, DateTime(2026, 12, 16, 20));
    expect(slots.first.body, contains('Receh hari ini'));
    expect(slots.map((slot) => slot.id).toSet(), hasLength(7));
  });

  test('setelah jam lewat, jadwal mulai besok', () {
    final slots = buildReminderSlots(
      now: DateTime(2026, 12, 10, 21),
      hour: 20,
      tone: 'serius',
    );

    expect(slots.first.date, DateTime(2026, 12, 11, 20));
    expect(slots.first.body, 'Waktunya mencatat pengeluaran hari ini.');
  });

  test('includeToday false mulai besok', () {
    final slots = buildReminderSlots(
      now: now,
      hour: 20,
      tone: 'galak',
      includeToday: false,
    );

    expect(slots.first.date, DateTime(2026, 12, 11, 20));
    expect(slots.first.body, contains('Nanti uangnya ke mana'));
  });

  test('interval dua hari dipakai saat cooldown', () {
    final slots = buildReminderSlots(
      now: now,
      hour: 20,
      tone: 'santai',
      intervalDays: 2,
    );

    expect(slots[1].date, DateTime(2026, 12, 12, 20));
    expect(slots[2].date, DateTime(2026, 12, 14, 20));
  });

  test('id notifikasi stabil dan hanya dari hari', () {
    expect(
      reminderIdFor(DateTime(2026, 12, 10, 20)),
      reminderIdFor(DateTime(2026, 12, 10, 8)),
    );
    expect(reminderIdFor(DateTime(2026, 12, 10)), greaterThanOrEqualTo(1000));
  });
}
