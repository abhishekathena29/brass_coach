import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/widgets/panel.dart';
import '../../../../shared/widgets/screen_scroll.dart';
import '../../../../shared/widgets/screen_title.dart';
import '../../../practice/data/practice_store.dart';
import '../../../practice/domain/practice_progression.dart';
import '../../domain/practice_streaks.dart';

class PracticeChallengePage extends StatelessWidget {
  const PracticeChallengePage({
    super.key,
    required this.store,
    required this.challengeId,
  });

  final PracticeStore store;
  final String challengeId;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final challenge = PracticeProgression.challenges
          .where((item) => item.id == challengeId)
          .firstOrNull;
      if (challenge == null) {
        return const ScreenScroll(
          children: [ScreenTitle(title: 'Challenge not found')],
        );
      }
      final sessionPoints = store.sessions.fold<int>(
        0,
        (total, session) => total + session.pointsEarned,
      );
      final progression = PracticeProgression(
        practicePoints: store.data.practicePoints > sessionPoints
            ? store.data.practicePoints
            : sessionPoints,
        sessions: store.data.completedSessionCount > store.sessions.length
            ? store.data.completedSessionCount
            : store.sessions.length,
        bestStreak:
            store.data.bestPracticeStreak >
                PracticeStreaks.calculate(store.sessions).bestDaily
            ? store.data.bestPracticeStreak
            : PracticeStreaks.calculate(store.sessions).bestDaily,
      );
      final unlocked = progression.level >= challenge.level;
      final completed = store.data.progressionClaims.contains(
        'challenge-${challenge.id}',
      );
      return ScreenScroll(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => context.go('/progress'),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Progress'),
            ),
          ),
          ScreenTitle(title: challenge.title, sub: 'An optional practice idea'),
          if (unlocked && !completed)
            FilledButton.icon(
              onPressed: () => context.go(
                '/practice/main?challenge=${Uri.encodeComponent(challenge.id)}&attempt=${DateTime.now().microsecondsSinceEpoch}',
              ),
              icon: const Icon(Icons.play_arrow),
              label: const Text('Start challenge practice'),
            )
          else
            OutlinedButton(
              onPressed: () => context.go('/practice/main'),
              child: const Text('Open regular practice'),
            ),
          const SizedBox(height: 16),
          Panel(
            tone: PanelTone.sage,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  challenge.description,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                Text('One-time reward: +${challenge.bonus} garden notes'),
                const SizedBox(height: 8),
                Text(
                  completed
                      ? 'Completed! You can still practice this idea whenever you like.'
                      : unlocked
                      ? 'Choose your own difficulty and music. Save the session when you finish to claim the bonus.'
                      : 'Opens at level ${challenge.level}. All regular practice is available now.',
                ),
              ],
            ),
          ),
        ],
      );
    },
  );
}
