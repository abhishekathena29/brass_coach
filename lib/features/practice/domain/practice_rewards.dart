class PracticeRewards {
  static const base = 10;
  static const firstDaily = 5;
  static const firstWeekly = 15;
  static const firstMonthly = 30;

  static int durationBonus(int seconds) {
    if (seconds >= 30 * 60) return 20;
    if (seconds >= 20 * 60) return 10;
    if (seconds >= 10 * 60) return 5;
    return 0;
  }

  static int streakBonus(int days) {
    if (days >= 7) return 20;
    if (days >= 4) return 10;
    if (days >= 2) return 5;
    return 0;
  }

  static int points({
    required int durationSeconds,
    required bool firstToday,
    required bool firstThisWeek,
    required bool firstThisMonth,
    required int dailyStreak,
  }) =>
      base +
      durationBonus(durationSeconds) +
      (firstToday ? firstDaily + streakBonus(dailyStreak) : 0) +
      (firstThisWeek ? firstWeekly : 0) +
      (firstThisMonth ? firstMonthly : 0);

  /// Counts consecutive practice days ending yesterday. Multiple sessions on
  /// one day count once, and today's sessions do not change the result.
  static int previousDayStreak(Iterable<DateTime> dates, DateTime now) {
    final days = dates
        .map((date) => DateTime(date.year, date.month, date.day))
        .toSet();
    var cursor = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(const Duration(days: 1));
    var streak = 0;
    while (days.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }
}
