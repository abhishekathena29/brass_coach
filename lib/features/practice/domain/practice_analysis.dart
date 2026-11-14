import 'dart:math' as math;

import 'package:khuur_pitch/khuur_pitch.dart';

class PracticeAnalysis {
  const PracticeAnalysis({
    required this.frameCount,
    required this.confidentFrameCount,
    required this.noteChanges,
    required this.distinctNotes,
    required this.feedback,
    this.lowNote,
    this.highNote,
    this.pitchVariationCents,
    this.inputLevelVariationDb,
  });

  final int frameCount;
  final int confidentFrameCount;
  final int noteChanges;
  final int distinctNotes;
  final String? lowNote;
  final String? highNote;
  final int? pitchVariationCents;
  final double? inputLevelVariationDb;
  final List<String> feedback;

  bool get hasReliablePitch => confidentFrameCount >= 5 && lowNote != null;

  Map<String, dynamic> toMap() => {
    'frameCount': frameCount,
    'confidentFrameCount': confidentFrameCount,
    'noteChanges': noteChanges,
    'distinctNotes': distinctNotes,
    'lowNote': lowNote,
    'highNote': highNote,
    'pitchVariationCents': pitchVariationCents,
    'inputLevelVariationDb': inputLevelVariationDb,
    'feedback': feedback,
  };

  factory PracticeAnalysis.fromMap(Map<String, dynamic> map) =>
      PracticeAnalysis(
        frameCount: (map['frameCount'] as num?)?.toInt() ?? 0,
        confidentFrameCount: (map['confidentFrameCount'] as num?)?.toInt() ?? 0,
        noteChanges: (map['noteChanges'] as num?)?.toInt() ?? 0,
        distinctNotes: (map['distinctNotes'] as num?)?.toInt() ?? 0,
        lowNote: map['lowNote'] as String?,
        highNote: map['highNote'] as String?,
        pitchVariationCents: (map['pitchVariationCents'] as num?)?.toInt(),
        inputLevelVariationDb: (map['inputLevelVariationDb'] as num?)
            ?.toDouble(),
        feedback: (map['feedback'] as List<dynamic>? ?? [])
            .whereType<String>()
            .toList(),
      );
}

class PracticeAnalyzer {
  static const _noteNames = [
    'C',
    'C♯',
    'D',
    'D♯',
    'E',
    'F',
    'F♯',
    'G',
    'G♯',
    'A',
    'A♯',
    'B',
  ];

  static PracticeAnalysis analyze(
    List<PitchFrame> frames, {
    required String focus,
    required String goal,
  }) {
    final valid = frames
        .where(
          (frame) =>
              frame.hz != null &&
              frame.hz!.isFinite &&
              frame.hz! >= 50 &&
              frame.hz! <= 1600 &&
              frame.clarity >= 0.80 &&
              frame.rmsDb > -55,
        )
        .toList();
    if (valid.length < 5) {
      return PracticeAnalysis(
        frameCount: frames.length,
        confidentFrameCount: valid.length,
        noteChanges: 0,
        distinctNotes: 0,
        feedback: const [
          'I could not hear enough clear notes to summarize this take. Try a quieter room and keep the instrument near the microphone.',
        ],
      );
    }

    final noteNumbers = valid
        .map((frame) => _midi(frame.hz!))
        .toList(growable: false);
    final counts = <int, int>{};
    for (final note in noteNumbers) {
      counts.update(note, (count) => count + 1, ifAbsent: () => 1);
    }
    final stableNotes = counts.entries
        .where((entry) => entry.value >= 2)
        .map((entry) => entry.key)
        .toSet();
    final noteRange = stableNotes.toList()..sort();
    final noteChanges = _countChanges(noteNumbers);
    final pitchVariation = _pitchVariation(valid, noteNumbers);
    final levels = valid.map((frame) => frame.rmsDb).toList()..sort();
    final inputVariation = levels.length < 5
        ? 0.0
        : (levels[(levels.length * 0.9).floor().clamp(0, levels.length - 1)] -
              levels[(levels.length * 0.1).floor().clamp(
                0,
                levels.length - 1,
              )]);

    final low = noteRange.isEmpty
        ? noteNumbers.reduce(math.min)
        : noteRange.first;
    final high = noteRange.isEmpty
        ? noteNumbers.reduce(math.max)
        : noteRange.last;
    final feedback = <String>[];
    if (goal.trim().isNotEmpty) {
      feedback.add('Your current goal: ${goal.trim()}');
    }
    feedback.add(
      'Detected sounding notes from ${_label(low)} to ${_label(high)}.',
    );
    if (pitchVariation == null) {
      feedback.add(
        'Play a few longer notes to get a reading on pitch steadiness.',
      );
    } else if (pitchVariation <= 18) {
      feedback.add('The held pitches stayed fairly centered.');
    } else {
      feedback.add(
        'There was some movement within held notes; try a relaxed long tone between phrases.',
      );
    }
    if (focus == 'Range') {
      feedback.add(
        'Explore near the edges of that range only while the notes stay comfortable.',
      );
    } else if (focus == 'Fluency') {
      feedback.add(
        'The tracker heard $noteChanges note changes; repeat the passage slowly and aim for smooth connections.',
      );
    } else {
      feedback.add(
        'This checks range and steadiness; it does not compare notes or rhythm with your score.',
      );
    }
    if (inputVariation >= 12) {
      feedback.add(
        'The captured sound level varied. Keep your distance from the microphone consistent when comparing takes.',
      );
    }

    return PracticeAnalysis(
      frameCount: frames.length,
      confidentFrameCount: valid.length,
      noteChanges: noteChanges,
      distinctNotes: stableNotes.length,
      lowNote: _label(low),
      highNote: _label(high),
      pitchVariationCents: pitchVariation,
      inputLevelVariationDb: inputVariation,
      feedback: feedback,
    );
  }

  static int _midi(double hz) =>
      (69 + 12 * (math.log(hz / 440) / math.ln2)).round();

  static String _label(int midi) => '${_noteNames[midi % 12]}${midi ~/ 12 - 1}';

  static int _countChanges(List<int> notes) {
    var changes = 0;
    int? previous;
    for (var i = 0; i < notes.length;) {
      var end = i + 1;
      while (end < notes.length && notes[end] == notes[i]) {
        end++;
      }
      if (end - i >= 2) {
        if (previous != null && previous != notes[i]) changes++;
        previous = notes[i];
      }
      i = end;
    }
    return changes;
  }

  static int? _pitchVariation(List<PitchFrame> frames, List<int> notes) {
    final deviations = <double>[];
    for (var i = 0; i < frames.length;) {
      var end = i + 1;
      while (end < frames.length && notes[end] == notes[i]) {
        end++;
      }
      if (end - i >= 5) {
        final hz = frames.sublist(i, end).map((frame) => frame.hz!).toList()
          ..sort();
        final center = hz[hz.length ~/ 2];
        deviations.addAll(
          hz.map((value) => (1200 * math.log(value / center) / math.ln2).abs()),
        );
      }
      i = end;
    }
    if (deviations.isEmpty) return null;
    deviations.sort();
    return deviations[deviations.length ~/ 2].round();
  }
}
