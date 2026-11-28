import 'package:brass_coach/features/practice/data/practice_store.dart';
import 'package:brass_coach/features/practice/domain/practice_rewards.dart';
import 'package:brass_coach/features/progress/presentation/pages/practice_garden_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('duration tiers and streak bonuses have clear boundaries', () {
    expect(PracticeRewards.durationBonus(599), 0);
    expect(PracticeRewards.durationBonus(600), 5);
    expect(PracticeRewards.durationBonus(1200), 10);
    expect(PracticeRewards.durationBonus(1800), 20);
    expect(PracticeRewards.streakBonus(1), 0);
    expect(PracticeRewards.streakBonus(2), 5);
    expect(PracticeRewards.streakBonus(4), 10);
    expect(PracticeRewards.streakBonus(7), 20);
  });

  test('notes grow with duration and consecutive practice days', () async {
    var now = DateTime(2026, 11, 2, 12);
    final store = MemoryPracticeStore(clock: () => now);
    PracticeSessionDraft draft(int seconds) => PracticeSessionDraft(
      piece: 'Scales',
      focus: 'Tone',
      durationSeconds: seconds,
      instrument: 'Trumpet',
      level: 'Beginner',
      goal: 'Tone',
      warmup: '',
      speedPercent: 100,
    );

    expect(await store.logSession(draft(0)), 60);
    expect(await store.logSession(draft(600)), 35);
    now = DateTime(2026, 11, 3, 12);
    expect(await store.logSession(draft(1200)), 30);
    now = DateTime(2026, 11, 5, 12);
    expect(await store.logSession(draft(1800)), 35);
    expect(store.data.gardenNotes, 160);
    expect(store.sessions.first.pointsEarned, 35);
    expect(store.data.practicePoints, 140);
    expect(store.data.progressionClaims, contains('level-2'));
  });

  testWidgets('garden explains earning tiers and the current streak', (
    tester,
  ) async {
    final store = MemoryPracticeStore();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: PracticeGardenPage(store: store)),
      ),
    );
    await Scrollable.ensureVisible(
      tester.element(find.text('How to earn music notes')),
      alignment: 0.4,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('How to earn music notes'));
    await tester.pumpAndSettle();
    expect(find.text('Every saved session: +10'), findsOneWidget);
    expect(
      find.text('Practice 10–19 min: +5 · 20–29 min: +10 · 30+ min: +20'),
      findsOneWidget,
    );
    expect(find.text('🔥 0 day streak'), findsOneWidget);
    expect(find.text('Practice today to start your streak.'), findsOneWidget);
  });
}
