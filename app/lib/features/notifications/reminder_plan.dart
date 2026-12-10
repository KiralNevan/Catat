class ReminderSlot {
  const ReminderSlot({
    required this.id,
    required this.date,
    required this.title,
    required this.body,
  });

  final int id;
  final DateTime date;
  final String title;
  final String body;
}

const reminderCopy = <String, String>{
  'santai': 'Udah catat belum? Receh hari ini jangan hilang, ya.',
  'serius': 'Waktunya mencatat pengeluaran hari ini.',
  'galak': 'Hari ini belum catat. Nanti uangnya ke mana, hah?',
};

String reminderBodyFor(String tone) =>
    reminderCopy[tone] ?? reminderCopy['santai']!;

int reminderIdFor(DateTime date) {
  final start = DateTime(date.year, 1, 1);
  final day =
      DateTime(date.year, date.month, date.day).difference(start).inDays + 1;
  return 1000 + day % 7;
}

List<ReminderSlot> buildReminderSlots({
  required DateTime now,
  required int hour,
  required String tone,
  int intervalDays = 1,
  int days = 7,
  bool includeToday = true,
}) {
  final todayAtHour = DateTime(now.year, now.month, now.day, hour);
  var start = todayAtHour;
  if (!includeToday || !start.isAfter(now)) {
    start = start.add(const Duration(days: 1));
  }

  final safeInterval = intervalDays < 1 ? 1 : intervalDays;
  final body = reminderBodyFor(tone);
  return [
    for (var index = 0; index < days; index++)
      ReminderSlot(
        id: reminderIdFor(start.add(Duration(days: index * safeInterval))),
        date: start.add(Duration(days: index * safeInterval)),
        title: 'Catat',
        body: body,
      ),
  ];
}
