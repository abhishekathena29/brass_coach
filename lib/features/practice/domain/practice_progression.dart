class PracticeMilestone {
  const PracticeMilestone(this.id, this.label, this.bonus, this.reached);

  final String id;
  final String label;
  final int bonus;
  final bool Function(PracticeProgression) reached;
}

class PracticeChallenge {
  const PracticeChallenge(
    this.id,
    this.title,
    this.description,
    this.level,
    this.bonus,
  );

  final String id;
  final String title;
  final String description;
  final int level;
  final int bonus;

  bool completed({
    required String focus,
    required int durationSeconds,
    required String recordingName,
  }) => switch (id) {
    'range' => focus == 'Range' && durationSeconds >= 10 * 60,
    'fluency' => focus == 'Fluency' && durationSeconds >= 10 * 60,
    'reflect' => recordingName.isNotEmpty && durationSeconds >= 10 * 60,
    _ => false,
  };
}

class PracticeProgression {
  const PracticeProgression({
    required this.practicePoints,
    required this.sessions,
    required this.bestStreak,
  });

  final int practicePoints;
  final int sessions;
  final int bestStreak;

  // Session and consistency credits keep progress achievable at any pace.
  int get score => practicePoints + sessions * 10 + bestStreak * 5;

  static const thresholds = [0, 100, 250, 450, 700, 1000];
  static const names = [
    'First notes',
    'Steady player',
    'Sound explorer',
    'Confident player',
    'Creative musician',
    'Garden virtuoso',
  ];

  int get level {
    for (var i = thresholds.length - 1; i >= 0; i--) {
      if (score >= thresholds[i]) return i + 1;
    }
    return 1;
  }

  String get name => names[level - 1];
  int? get nextThreshold =>
      level < thresholds.length ? thresholds[level] : null;
  int get levelStart => thresholds[level - 1];

  static const challenges = <PracticeChallenge>[
    PracticeChallenge(
      'range',
      'Range explorer',
      'Save 10 minutes with Range focus. Play at a comfortable difficulty.',
      2,
      20,
    ),
    PracticeChallenge(
      'fluency',
      'Fluency flow',
      'Save 10 minutes with Fluency focus. Choose your own tempo.',
      3,
      25,
    ),
    PracticeChallenge(
      'reflect',
      'Listen and reflect',
      'Save 10 minutes with a loaded recording. Notice one thing you like.',
      4,
      30,
    ),
  ];

  static final milestones = <PracticeMilestone>[
    PracticeMilestone('level-2', 'Reach level 2', 20, (p) => p.level >= 2),
    PracticeMilestone('level-3', 'Reach level 3', 30, (p) => p.level >= 3),
    PracticeMilestone('level-5', 'Reach level 5', 50, (p) => p.level >= 5),
    PracticeMilestone(
      'sessions-5',
      'Save 5 sessions',
      15,
      (p) => p.sessions >= 5,
    ),
    PracticeMilestone(
      'sessions-20',
      'Save 20 sessions',
      40,
      (p) => p.sessions >= 20,
    ),
    PracticeMilestone(
      'streak-3',
      'Practise 3 days in a row',
      20,
      (p) => p.bestStreak >= 3,
    ),
    PracticeMilestone(
      'streak-7',
      'Practise 7 days in a row',
      50,
      (p) => p.bestStreak >= 7,
    ),
  ];

  static int bestStreakFor(Iterable<DateTime> dates) {
    final days =
        dates
            .map((date) => DateTime(date.year, date.month, date.day))
            .toSet()
            .toList()
          ..sort();
    var best = 0;
    var running = 0;
    DateTime? previous;
    for (final day in days) {
      running = previous != null && day.difference(previous).inDays == 1
          ? running + 1
          : 1;
      if (running > best) best = running;
      previous = day;
    }
    return best;
  }
}
