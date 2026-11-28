import 'package:brass_coach/app.dart';
import 'package:brass_coach/features/auth/data/local_auth_service.dart';
import 'package:brass_coach/features/practice/data/practice_store.dart';
import 'package:brass_coach/features/practice/domain/practice_progression.dart';
import 'package:brass_coach/features/progress/presentation/pages/progress_page.dart';
import 'package:brass_coach/features/today/presentation/pages/today_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('today gently points to the next optional challenge', (
    tester,
  ) async {
    final store = MemoryPracticeStore();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: TodayPage(store: store)),
      ),
    );

    expect(
      find.textContaining('Reach level 2 to unlock Range explorer'),
      findsOneWidget,
    );
    expect(find.text('Explore rewards'), findsOneWidget);
  });

  test('levels, challenges, and milestones use earned notes without restricting practice', () async {
    var now = DateTime(2026, 11, 2, 12);
    final store = MemoryPracticeStore(clock: () => now);
    PracticeSessionDraft draft(
      String focus,
      int seconds, {
      String challengeId = '',
    }) => PracticeSessionDraft(
      piece: 'My choice',
      focus: focus,
      durationSeconds: seconds,
      instrument: 'Trumpet',
      level: 'Beginner',
      goal: 'My own goal',
      warmup: '',
      speedPercent: 100,
      challengeId: challengeId,
    );

    expect(await store.logSession(draft('Practice with music', 0)), 60);
    expect(await store.logSession(draft('Practice with music', 0)), 10);
    expect(await store.logSession(draft('Practice with music', 0)), 30);
    final level = PracticeProgression(
      practicePoints: store.data.practicePoints,
      sessions: store.data.completedSessionCount,
      bestStreak: store.data.bestPracticeStreak,
    ).level;
    expect(level, 2);
    expect(store.data.progressionClaims, contains('level-2'));

    now = DateTime(2026, 11, 3, 12);
    expect(await store.logSession(draft('Range', 600)), 25);
    expect(store.data.progressionClaims, isNot(contains('challenge-range')));
    expect(
      await store.logSession(draft('Range', 600, challengeId: 'range')),
      50,
    );
    expect(store.data.progressionClaims, contains('challenge-range'));
    expect(
      await store.logSession(draft('Range', 600, challengeId: 'range')),
      15,
    );
    expect(
      store.data.progressionClaims.where((id) => id == 'challenge-range'),
      hasLength(1),
    );

    final levelBeforePurchase = PracticeProgression(
      practicePoints: store.data.practicePoints,
      sessions: store.data.completedSessionCount,
      bestStreak: store.data.bestPracticeStreak,
    ).level;
    await store.purchaseGardenItem('flower', 20);
    expect(
      PracticeProgression(
        practicePoints: store.data.practicePoints,
        sessions: store.data.completedSessionCount,
        bestStreak: store.data.bestPracticeStreak,
      ).level,
      levelBeforePurchase,
    );

    now = DateTime(2026, 11, 4, 12);
    expect(await store.logSession(draft('Practice with music', 0)), 40);
    expect(store.data.progressionClaims, contains('streak-3'));
    expect(await store.logSession(draft('Practice with music', 0)), 40);
    expect(store.data.progressionClaims, contains('level-3'));
  });

  testWidgets('progress shows levels and optional challenges', (tester) async {
    final store = MemoryPracticeStore();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ProgressPage(store: store)),
      ),
    );
    expect(find.text('Level 1 · First notes'), findsOneWidget);
    expect(find.text('Optional challenges'), findsOneWidget);
    expect(find.text('Milestone rewards'), findsOneWidget);
    await Scrollable.ensureVisible(
      tester.element(find.text('Optional challenges')),
      alignment: 0.4,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Optional challenges'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Your regular practice and tools are always open'),
      findsOneWidget,
    );
  });

  testWidgets('challenge details and practice open as separate screens', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 667);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final auth = LocalAuthService();
    final store = MemoryPracticeStore();
    await store.save({
      'displayName': 'Alex',
      'instrument': 'Trumpet',
      'level': 'Beginner',
      'goal': 'Enjoy playing',
    });
    const draft = PracticeSessionDraft(
      piece: 'My choice',
      focus: 'Practice with music',
      durationSeconds: 0,
      instrument: 'Trumpet',
      level: 'Beginner',
      goal: 'Enjoy playing',
      warmup: '',
      speedPercent: 100,
    );
    for (var i = 0; i < 3; i++) {
      await store.logSession(draft);
    }
    await auth.signIn('player@example.com', 'password123');
    await tester.pumpWidget(
      BrassCoachApp(authService: auth, practiceStore: store),
    );
    await tester.pumpAndSettle();

    expect(find.text('Level 2 · Steady player'), findsOneWidget);
    await Scrollable.ensureVisible(
      tester.element(find.text('Try Range explorer')),
      alignment: 0.4,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Try Range explorer'));
    await tester.pumpAndSettle();
    expect(find.text('An optional practice idea'), findsOneWidget);
    await tester.tap(find.text('Progress'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Today'));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Practice'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Main practice'));
    await tester.pumpAndSettle();
    expect(find.text('Range explorer · +20 notes'), findsNothing);

    await tester.tap(find.bySemanticsLabel('Progress'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Optional challenges'));
    await tester.tap(find.text('Optional challenges'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Range explorer'));
    await tester.tap(find.text('Range explorer'));
    await tester.pumpAndSettle();
    expect(find.text('An optional practice idea'), findsOneWidget);
    expect(find.text('Main practice'), findsNothing);

    await tester.tap(find.text('Start challenge practice'));
    await tester.pumpAndSettle();
    expect(find.text('Main practice'), findsOneWidget);
    expect(find.text('Range explorer · +20 notes'), findsOneWidget);
    expect(find.text('An optional practice idea'), findsNothing);
    await tester.tap(find.byTooltip('Dismiss challenge'));
    await tester.pumpAndSettle();
    expect(find.text('Range explorer · +20 notes'), findsNothing);

    await tester.tap(find.bySemanticsLabel('Progress'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start challenge practice'));
    await tester.pumpAndSettle();
    expect(find.text('Range explorer · +20 notes'), findsOneWidget);
  });
}
