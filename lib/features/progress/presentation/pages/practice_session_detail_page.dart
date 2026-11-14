import 'package:flutter/material.dart';

import '../../../../shared/widgets/panel.dart';
import '../../../../shared/widgets/screen_scroll.dart';
import '../../../../shared/widgets/screen_title.dart';
import '../../../practice/data/practice_store.dart';

class PracticeSessionDetailPage extends StatelessWidget {
  const PracticeSessionDetailPage({super.key, required this.session});
  final PracticeSession? session;

  @override
  Widget build(BuildContext context) {
    final item = session;
    if (item == null) {
      return const ScreenScroll(
        children: [
          ScreenTitle(title: 'Session details'),
          Panel(
            tone: PanelTone.plain,
            bordered: true,
            child: Text('This session could not be found.'),
          ),
        ],
      );
    }
    final analysis = item.analysis;
    return ScreenScroll(
      children: [
        ScreenTitle(title: item.piece, sub: '${item.at.toLocal()}'),
        Panel(
          tone: PanelTone.sage,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _detail('Time spent', _duration(item.durationSeconds)),
              _detail('Practice focus', item.focus),
              _detail('Instrument', item.instrument),
              _detail('Level', item.level),
              _detail('Goal', item.goal),
              _detail('Warm-up', item.warmup),
              _detail(
                'Tempo',
                item.bpm == null
                    ? ''
                    : '${item.bpm} BPM · ${item.speedPercent}% speed',
              ),
              _detail('Recording', item.recordingName),
              _detail('Rewards earned', '${item.pointsEarned} music notes'),
              if (item.instrument.isEmpty &&
                  item.goal.isEmpty &&
                  item.bpm == null)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'Additional details were not recorded for this older session.',
                  ),
                ),
            ],
          ),
        ),
        if (analysis != null) ...[
          const SizedBox(height: 14),
          const ScreenTitle(
            title: 'Audio feedback',
            sub: 'Measured from this practice take',
          ),
          Panel(
            tone: PanelTone.lilac,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (analysis.lowNote != null && analysis.highNote != null)
                  _detail(
                    'Sounding range',
                    '${analysis.lowNote} – ${analysis.highNote}',
                  ),
                _detail(
                  'Clear note frames',
                  '${analysis.confidentFrameCount} of ${analysis.frameCount}',
                ),
                if (analysis.pitchVariationCents != null)
                  _detail(
                    'Held-note movement',
                    'About ${analysis.pitchVariationCents} cents',
                  ),
                if (analysis.inputLevelVariationDb != null)
                  _detail(
                    'Sound level variation',
                    '${analysis.inputLevelVariationDb!.toStringAsFixed(1)} dB',
                  ),
                for (final note in analysis.feedback)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text('• $note'),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _detail(String label, String value) => value.isEmpty
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 125,
                child: Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              Expanded(child: Text(value)),
            ],
          ),
        );
  static String _duration(int seconds) => seconds < 60
      ? '$seconds seconds'
      : '${seconds ~/ 60} min ${seconds % 60} sec';
}
