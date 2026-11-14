import 'dart:async';
import 'dart:typed_data';

import 'package:khuur_pitch/khuur_pitch.dart';
import 'package:record/record.dart';

/// Streams microphone PCM through the local pitch tracker. Audio is never saved.
class PracticeAudioCapture {
  final AudioRecorder _recorder = AudioRecorder();
  StreamSubscription<PitchFrame>? _subscription;
  StreamSubscription<Uint8List>? _pcmSubscription;
  StreamController<AudioChunk>? _chunks;
  int? _carryByte;
  bool _started = false;

  Future<void> start(void Function(PitchFrame) onFrame) async {
    if (!await _recorder.hasPermission()) {
      throw StateError('Microphone permission is needed for audio feedback.');
    }
    _chunks = StreamController<AudioChunk>();
    _subscription = PitchTracker(
      minHz: 50,
      maxHz: 1600,
    ).track(_chunks!.stream).listen(onFrame, onError: (Object error) {});
    try {
      final pcm = await _recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 44100,
          numChannels: 1,
          autoGain: false,
          echoCancel: false,
          noiseSuppress: false,
          streamBufferSize: 8192,
        ),
      );
      _started = true;
      _pcmSubscription = pcm.listen(
        _onPcm,
        onError: (Object error) {
          _chunks?.addError(error);
        },
      );
    } catch (_) {
      await _chunks?.close();
      _chunks = null;
      await _subscription?.cancel();
      _subscription = null;
      rethrow;
    }
  }

  void _onPcm(Uint8List bytes) {
    final samples = Float32List(
      (bytes.length + (_carryByte == null ? 0 : 1)) ~/ 2,
    );
    var source = 0;
    var target = 0;
    if (_carryByte case final carry? when bytes.isNotEmpty) {
      final value = (carry | (bytes[0] << 8)).toSigned(16);
      samples[target++] = value / 32768.0;
      source++;
      _carryByte = null;
    }
    while (source + 1 < bytes.length) {
      final value = (bytes[source] | (bytes[source + 1] << 8)).toSigned(16);
      samples[target++] = value / 32768.0;
      source += 2;
    }
    if (source < bytes.length) _carryByte = bytes[source];
    if (target > 0) {
      _chunks?.add(
        AudioChunk(Float32List.sublistView(samples, 0, target), 44100),
      );
    }
  }

  Future<void> stop() async {
    if (_started) await _recorder.stop();
    _started = false;
    await _pcmSubscription?.cancel();
    _pcmSubscription = null;
    await _chunks?.close();
    _chunks = null;
    await _subscription?.cancel();
    _subscription = null;
    _carryByte = null;
  }

  Future<void> dispose() async {
    await stop();
    await _recorder.dispose();
  }
}
