import 'dart:async';

import 'package:just_audio/just_audio.dart';

/// Plays the regular click or a brighter click on the strong beat.
class MetronomeSound {
  final _regular = AudioPlayer();
  final _accent = AudioPlayer();
  late final Future<void> _ready = _load();
  bool _regularAvailable = false;
  bool _accentAvailable = false;

  Future<void> prepare() => _ready;

  Future<void> _load() async {
    await Future.wait([_loadRegular(), _loadAccent()]);
  }

  Future<void> _loadRegular() async {
    try {
      await _regular.setAsset('assets/audio/metronome_click.wav');
      _regularAvailable = true;
    } catch (_) {
      // The beat indicator remains usable without audio.
    }
  }

  Future<void> _loadAccent() async {
    try {
      await _accent.setAsset('assets/audio/metronome_accent.wav');
      _accentAvailable = true;
    } catch (_) {
      // A regular click is used if the accent cannot be loaded.
    }
  }

  Future<void> play({required bool accent}) async {
    await _ready;
    if (!_regularAvailable && !_accentAvailable) return;
    final player = (accent && _accentAvailable) || !_regularAvailable
        ? _accent
        : _regular;
    try {
      await player.seek(Duration.zero);
      unawaited(player.play().catchError((Object _) {}));
    } catch (_) {
      // The visual beat still runs if audio output stops.
    }
  }

  void dispose() {
    unawaited(_regular.dispose());
    unawaited(_accent.dispose());
  }
}
