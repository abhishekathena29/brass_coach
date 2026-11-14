import '../../../features/practice/data/practice_store.dart';

class PracticeStreaks {
  const PracticeStreaks({
    required this.daily,
    required this.weekly,
    required this.monthly,
    required this.bestDaily,
  });

  final int daily;
  final int weekly;
  final int monthly;
  final int bestDaily;

  factory PracticeStreaks.calculate(
    List<PracticeSession> sessions, {
    DateTime? now,
  }) {
    final today = now ?? DateTime.now();
    final days = sessions
        .map((session) => session.at.toLocal())
        .map((date) => DateTime(date.year, date.month, date.day))
        .toSet();
    final weeks = days.map(_mondayOf).toSet();
    final months = days.map((date) => date.year * 12 + date.month).toSet();

    final currentDay = DateTime(today.year, today.month, today.day);
    final dailyStart = days.contains(currentDay)
        ? currentDay
        : currentDay.subtract(const Duration(days: 1));
    var daily = 0;
    for (
      var cursor = dailyStart;
      days.contains(cursor);
      cursor = cursor.subtract(const Duration(days: 1))
    ) {
      daily++;
    }

    var currentWeek = _mondayOf(currentDay);
    if (!weeks.contains(currentWeek)) {
      currentWeek = currentWeek.subtract(const Duration(days: 7));
    }
    var weekly = 0;
    for (
      var cursor = currentWeek;
      weeks.contains(cursor);
      cursor = cursor.subtract(const Duration(days: 7))
    ) {
      weekly++;
    }

    var currentMonth = today.year * 12 + today.month;
    if (!months.contains(currentMonth)) currentMonth--;
    var monthly = 0;
    for (var cursor = currentMonth; months.contains(cursor); cursor--) {
      monthly++;
    }

    final sortedDays = days.toList()..sort();
    var best = 0;
    var running = 0;
    DateTime? previous;
    for (final date in sortedDays) {
      running = previous != null && date.difference(previous).inDays == 1
          ? running + 1
          : 1;
      if (running > best) best = running;
      previous = date;
    }

    return PracticeStreaks(
      daily: daily,
      weekly: weekly,
      monthly: monthly,
      bestDaily: best,
    );
  }
}

DateTime _mondayOf(DateTime date) =>
    date.subtract(Duration(days: date.weekday - 1));
