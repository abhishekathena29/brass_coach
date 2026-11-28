import 'package:brass_coach/features/practice/presentation/widgets/tuning_trail_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('pitch trail changes from an empty prompt to live readings', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    Widget chart(List<double?> samples, {bool listening = false}) =>
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(20),
              child: TuningTrailChart(
                samples: samples,
                listening: listening,
                noteLabel: samples.isEmpty ? null : 'A4',
              ),
            ),
          ),
        );

    await tester.pumpWidget(chart(const []));
    expect(find.text('Start listening to see your pitch'), findsOneWidget);
    expect(find.text('Live pitch'), findsOneWidget);

    await tester.pumpWidget(chart(const [], listening: true));
    expect(find.text('Play a note to draw your pitch'), findsOneWidget);

    await tester.pumpWidget(
      chart(const [-18, -5, 2, null, 6], listening: true),
    );
    expect(find.text('A4 · ±50 cents'), findsOneWidget);
    expect(find.text('Play a note to draw your pitch'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
