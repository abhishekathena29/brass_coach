import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/panel.dart';
import '../../../../shared/widgets/screen_scroll.dart';
import '../../../../shared/widgets/screen_title.dart';
import '../../../../shared/widgets/stat_tile.dart';
import '../../../practice/data/practice_store.dart';
import '../../../practice/domain/practice_progression.dart';
import '../../domain/practice_streaks.dart';

class ProgressPage extends StatelessWidget {
  const ProgressPage({super.key, required this.store});
  final PracticeStore store;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final streaks = PracticeStreaks.calculate(store.sessions);
      final sessionPoints = store.sessions.fold<int>(
        0,
        (total, item) => total + item.pointsEarned,
      );
      final progression = PracticeProgression(
        practicePoints: store.data.practicePoints > sessionPoints
            ? store.data.practicePoints
            : sessionPoints,
        sessions: store.data.completedSessionCount > store.sessions.length
            ? store.data.completedSessionCount
            : store.sessions.length,
        bestStreak: store.data.bestPracticeStreak > streaks.bestDaily
            ? store.data.bestPracticeStreak
            : streaks.bestDaily,
      );
      final totalSeconds = store.sessions.fold<int>(
        0,
        (sum, item) => sum + item.durationSeconds,
      );
      final nextChallenge = PracticeProgression.challenges
          .where((challenge) => challenge.level > progression.level)
          .firstOrNull;
      final nextLevelReward = PracticeProgression.milestones
          .where(
            (milestone) => milestone.id == 'level-${progression.level + 1}',
          )
          .firstOrNull;
      return ScreenScroll(
        children: [
          const ScreenTitle(title: 'Progress', sub: 'Your practice, over time'),
          Panel(
            tone: PanelTone.sage,
            child: Column(
              children: [
                Row(
                  children: [
                    StatTile(
                      label: 'Sessions',
                      value: '${store.sessions.length}',
                    ),
                    const SizedBox(width: 8),
                    StatTile(
                      label: 'Practice time',
                      value: _duration(totalSeconds),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    StatTile(
                      label: 'Daily streak',
                      value: '🔥 ${streaks.daily}',
                    ),
                    const SizedBox(width: 8),
                    StatTile(label: 'Weekly', value: '✨ ${streaks.weekly}'),
                    const SizedBox(width: 8),
                    StatTile(label: 'Monthly', value: '🌙 ${streaks.monthly}'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Panel(
            tone: PanelTone.lilac,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Level ${progression.level} · ${progression.name}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                if (progression.nextThreshold case final next?) ...[
                  Text(
                    '${progression.score} / $next progress points to level ${progression.level + 1}',
                  ),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value:
                        (progression.score - progression.levelStart) /
                        (next - progression.levelStart),
                  ),
                ] else
                  const Text('Highest level reached. Keep playing your way!'),
                const SizedBox(height: 8),
                Text(
                  '${progression.practicePoints} practice notes · ${progression.sessions} sessions · best streak ${progression.bestStreak} days',
                ),
                const Text(
                  'Practice, saved sessions and streaks grow your level. Garden purchases never lower it.',
                ),
                if (nextChallenge != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Next: ${nextChallenge.title} at level ${nextChallenge.level}',
                  ),
                ],
                if (nextLevelReward != null)
                  Text(
                    'Next level reward: +${nextLevelReward.bonus} garden notes',
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Text('🌱', style: TextStyle(fontSize: 28)),
              title: const Text('Your practice garden'),
              subtitle: Text(
                '${store.data.gardenNotes} music notes · decorate your little garden',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/progress/garden'),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ExpansionTile(
              title: const Text('Optional challenges'),
              subtitle: const Text('Explore bonus ideas when you feel ready'),
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(
                    'Your regular practice and tools are always open.',
                  ),
                ),
                for (final challenge in PracticeProgression.challenges)
                  ListTile(
                    leading: Text(
                      progression.level >= challenge.level ? '🎵' : '✨',
                    ),
                    title: Text(challenge.title),
                    subtitle: Text(
                      store.data.progressionClaims.contains(
                            'challenge-${challenge.id}',
                          )
                          ? 'Completed · +${challenge.bonus} notes earned'
                          : progression.level >= challenge.level
                          ? '+${challenge.bonus} notes · ${challenge.description}'
                          : 'Opens at level ${challenge.level}',
                    ),
                    trailing:
                        store.data.progressionClaims.contains(
                          'challenge-${challenge.id}',
                        )
                        ? const Icon(Icons.check_circle_outline)
                        : progression.level >= challenge.level
                        ? const Icon(Icons.chevron_right)
                        : const Icon(Icons.lock_outline),
                    onTap: progression.level >= challenge.level
                        ? () =>
                              context.go('/progress/challenge/${challenge.id}')
                        : null,
                  ),
              ],
            ),
          ),
          Card(
            child: ExpansionTile(
              title: const Text('Milestone rewards'),
              subtitle: Text(
                '${PracticeProgression.milestones.where((m) => store.data.progressionClaims.contains(m.id)).length} of ${PracticeProgression.milestones.length} earned · bonus garden notes',
              ),
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text('Missed days never take rewards away.'),
                ),
                for (final milestone in PracticeProgression.milestones)
                  ListTile(
                    dense: true,
                    title: Text(milestone.label),
                    subtitle: Text(
                      store.data.progressionClaims.contains(milestone.id)
                          ? 'Earned'
                          : milestone.reached(progression)
                          ? 'Ready on your next saved session'
                          : 'Keep practicing at your pace',
                    ),
                    trailing: Text('+${milestone.bonus} 🎼'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Recent sessions',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          if (store.sessions.isEmpty)
            Panel(
              tone: PanelTone.plain,
              bordered: true,
              child: const Text(
                'No sessions saved yet. Complete a practice session to start your history.',
              ),
            )
          else
            for (final session in store.sessions) ...[
              Card(
                child: ListTile(
                  title: Text(
                    session.piece,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.foreground,
                    ),
                  ),
                  subtitle: Text(
                    '${session.focus} · ${session.at.day}/${session.at.month}/${session.at.year}\n${_duration(session.durationSeconds)} practiced · +${session.pointsEarned} notes',
                  ),
                  isThreeLine: true,
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push(
                    '/progress/session/${Uri.encodeComponent(session.id)}',
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
        ],
      );
    },
  );

  static String _duration(int seconds) =>
      seconds < 60 ? '${seconds}s' : '${seconds ~/ 60}m ${seconds % 60}s';
}
