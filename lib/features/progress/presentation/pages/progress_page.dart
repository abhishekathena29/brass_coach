import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/panel.dart';
import '../../../../shared/widgets/screen_scroll.dart';
import '../../../../shared/widgets/screen_title.dart';
import '../../../../shared/widgets/stat_tile.dart';
import '../../../practice/data/practice_store.dart';
import '../../domain/practice_streaks.dart';

class ProgressPage extends StatelessWidget {
  const ProgressPage({super.key, required this.store});
  final PracticeStore store;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final streaks = PracticeStreaks.calculate(store.sessions);
      final totalSeconds = store.sessions.fold<int>(
        0,
        (sum, item) => sum + item.durationSeconds,
      );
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
