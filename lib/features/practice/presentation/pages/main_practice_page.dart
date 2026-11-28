import 'dart:async';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';
import 'package:khuur_pitch/khuur_pitch.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/panel.dart';
import '../../../../shared/widgets/screen_scroll.dart';
import '../../../../shared/widgets/screen_title.dart';
import '../../../library/domain/library_tracks.dart';
import '../../data/practice_store.dart';
import '../../data/practice_audio_capture.dart';
import '../../domain/practice_analysis.dart';
import '../../domain/practice_progression.dart';
import '../widgets/metronome_sound.dart';

class MainPracticePage extends StatefulWidget {
  const MainPracticePage({
    super.key,
    this.initialSong,
    this.challengeId,
    required this.store,
  });

  final String? initialSong;
  final String? challengeId;
  final PracticeStore store;

  @override
  State<MainPracticePage> createState() => _MainPracticePageState();
}

class _MainPracticePageState extends State<MainPracticePage> {
  late LibraryTrack _song;
  bool _songSelected = false;
  String _focus = 'Practice with music';
  int _speedPercent = 100;
  Timer? _metronome;
  Timer? _saveDebounce;
  int _beat = 0;
  final _customTitle = TextEditingController();
  final _customBpm = TextEditingController();
  final _player = AudioPlayer();
  final _metronomeSound = MetronomeSound();
  String? _selectedRecordingId;
  String? _attemptedRecordingId;
  String? _loadedAudioName;
  bool _recordingReady = false;
  String? _audioError;
  bool _loadingAudio = false;
  bool _savingSession = false;
  bool _challengeDismissed = false;
  PracticeChallenge? get _activeChallenge => _challengeDismissed
      ? null
      : PracticeProgression.challenges
            .where((item) => item.id == widget.challengeId)
            .firstOrNull;
  final Stopwatch _practiceClock = Stopwatch()..start();
  Timer? _clockTimer;
  int _elapsedSeconds = 0;
  final PracticeAudioCapture _audioCapture = PracticeAudioCapture();
  final List<PitchFrame> _analysisFrames = [];
  PracticeAnalysis? _analysis;
  bool _capturingAudio = false;
  String? _captureError;

  bool get _isCustom =>
      _customTitle.text.trim().isNotEmpty || _loadedAudioName != null;
  String get _pieceName {
    final title = _customTitle.text.trim();
    if (title.isNotEmpty) return title;
    if (_loadedAudioName != null) return _loadedAudioName!;
    if (_songSelected) return _song.name;
    return _focus == 'Practice with music'
        ? 'Music practice'
        : '$_focus practice';
  }

  bool get _hasTempo {
    if (!_isCustom) return _songSelected;
    final bpm = int.tryParse(_customBpm.text);
    return bpm != null && bpm >= 40 && bpm <= 240;
  }

  int get _baseBpm =>
      _isCustom ? (int.tryParse(_customBpm.text) ?? 96) : _song.bpm;
  int get _practiceBpm => (_baseBpm * _speedPercent / 100).round();
  List<LibraryTrack> get _availableTracks => [
    ...libraryTracks,
    ...widget.store.pieces.map(
      (piece) => LibraryTrack(
        piece.name,
        piece.focus,
        piece.level,
        PanelTone.sage,
        piece.bpm,
      ),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _elapsedSeconds = _practiceClock.elapsed.inSeconds);
      }
    });
    final saved = widget.store.data;
    _song = _availableTracks.firstWhere(
      (track) => track.name == (widget.initialSong ?? saved.song),
      orElse: () => libraryTracks.first,
    );
    _songSelected = _availableTracks.any(
      (track) => track.name == (widget.initialSong ?? saved.song),
    );
    _focus = widget.initialSong == null ? saved.focus : 'Practice with music';
    if (widget.challengeId == 'range') _focus = 'Range';
    if (widget.challengeId == 'fluency') _focus = 'Fluency';
    _speedPercent = saved.speedPercent.clamp(50, 150);
    if (widget.initialSong == null) {
      _customTitle.text = saved.customTitle;
      _customBpm.text = saved.customBpm;
      if (saved.selectedRecordingId.isNotEmpty) {
        _selectedRecordingId = saved.selectedRecordingId;
        _loadedAudioName = saved.selectedRecordingName;
      }
    }
    widget.store.addListener(_onStoreChanged);
    _onStoreChanged();
    unawaited(_metronomeSound.prepare());
  }

  void _onStoreChanged() {
    final id = _selectedRecordingId;
    if (id == null || _attemptedRecordingId == id || _loadingAudio) return;
    final recording = widget.store.recordings
        .where((item) => item.id == id)
        .firstOrNull;
    if (recording == null) return;
    _attemptedRecordingId = id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _selectedRecordingId == recording.id) {
        unawaited(_openSavedRecording(recording, restore: true));
      }
    });
  }

  void _saveSettings() {
    widget.store
        .save({
          'song': _songSelected ? _song.name : '',
          'customTitle': _customTitle.text.trim(),
          'customBpm': _customBpm.text.trim(),
          'selectedRecordingId': _selectedRecordingId ?? '',
          'selectedRecordingName': _loadedAudioName ?? '',
          'focus': _focus,
          'speedPercent': _speedPercent,
        })
        .catchError((Object _) {});
    final recordingId = _selectedRecordingId;
    if (recordingId != null) {
      widget.store
          .updateRecording(
            recordingId,
            title: _customTitle.text.trim(),
            originalBpm: _customBpm.text.trim(),
            speedPercent: _speedPercent,
          )
          .catchError((Object _) {});
    }
  }

  void _saveTextSoon() {
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 450), _saveSettings);
  }

  Future<void> _logSession() async {
    setState(() => _savingSession = true);
    final challenge = _activeChallenge;
    final durationSeconds = _elapsedSeconds;
    try {
      final points = await widget.store.logSession(
        PracticeSessionDraft(
          piece: _pieceName,
          focus: _focus,
          durationSeconds: durationSeconds,
          instrument: widget.store.data.instrument,
          level: widget.store.data.level,
          goal: widget.store.data.goal,
          warmup: widget.store.data.selectedWarmup ?? '',
          bpm: _hasTempo ? _practiceBpm : null,
          speedPercent: _speedPercent,
          recordingName: _loadedAudioName ?? '',
          challengeId: challenge?.id ?? '',
          analysis: _analysis,
        ),
      );
      if (mounted) {
        if (challenge != null &&
            challenge.completed(
              focus: _focus,
              durationSeconds: durationSeconds,
              recordingName: _loadedAudioName ?? '',
            )) {
          setState(() => _challengeDismissed = true);
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Session saved · +$points music notes'),
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 96),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save this session. Try again.'),
            behavior: SnackBarBehavior.floating,
            margin: EdgeInsets.fromLTRB(16, 0, 16, 96),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _savingSession = false);
    }
  }

  void _playClick() {
    unawaited(
      _metronomeSound.play(
        accent: _beat == 1 && widget.store.data.accentFirstBeat,
      ),
    );
  }

  @override
  void dispose() {
    _metronome?.cancel();
    _clockTimer?.cancel();
    unawaited(_audioCapture.dispose());
    final hasUnsavedText = _saveDebounce?.isActive ?? false;
    _saveDebounce?.cancel();
    if (hasUnsavedText) _saveSettings();
    widget.store.removeListener(_onStoreChanged);
    _customTitle.dispose();
    _customBpm.dispose();
    _player.dispose();
    _metronomeSound.dispose();
    super.dispose();
  }

  Future<void> _pickAudio() async {
    setState(() {
      _loadingAudio = true;
      _audioError = null;
    });
    try {
      final file = await FilePicker.pickFile(type: FileType.audio);
      if (file == null) return;
      final contentType = _audioContentType(file.name);
      if (contentType == null) {
        throw ArgumentError('Choose an MP3, WAV, M4A, AAC, OGG, or FLAC file.');
      }
      final length = await file.length();
      if (length == null) {
        throw ArgumentError(
          'Could not read this recording’s size. Try another file.',
        );
      }
      if (length > 25 * 1024 * 1024) {
        throw ArgumentError('Choose an audio recording up to 25 MB.');
      }
      final recording = await widget.store.addRecording(
        name: file.name,
        bytes: await file.readAsBytes(),
        contentType: contentType,
      );
      if (mounted) await _openSavedRecording(recording);
    } catch (error) {
      if (mounted) {
        setState(
          () =>
              _audioError = error is ArgumentError ? error.message.toString() : 'Could not save this recording. Check your connection and Firebase Storage setup.',
        );
      }
    } finally {
      if (mounted) setState(() => _loadingAudio = false);
    }
  }

  String? _audioContentType(String name) {
    final extension = name.split('.').last.toLowerCase();
    return switch (extension) {
      'mp3' => 'audio/mpeg',
      'wav' => 'audio/wav',
      'm4a' => 'audio/mp4',
      'aac' => 'audio/aac',
      'ogg' => 'audio/ogg',
      'flac' => 'audio/flac',
      _ => null,
    };
  }

  Future<void> _openSavedRecording(
    PracticeRecording recording, {
    bool restore = false,
  }) async {
    if (!restore) _attemptedRecordingId = recording.id;
    if (mounted) {
      setState(() {
        _loadingAudio = true;
        _recordingReady = false;
        _audioError = null;
      });
    }
    try {
      final url = await widget.store.recordingUrl(recording);
      await _player.stop();
      await _player.setUrl(url);
      await _player.setSpeed(
        restore ? _speedPercent / 100 : recording.speedPercent / 100,
      );
      if (!mounted) return;
      setState(() {
        _selectedRecordingId = recording.id;
        _loadedAudioName = recording.name;
        _recordingReady = true;
        if (!restore) {
          _customTitle.text = recording.title.isNotEmpty
              ? recording.title
              : recording.name.replaceFirst(RegExp(r'\.[^.]+$'), '');
          _customBpm.text = recording.originalBpm;
          _speedPercent = recording.speedPercent.clamp(50, 150);
          _focus = 'Practice with music';
        }
      });
      _updateTempo();
      if (!restore) _saveSettings();
    } catch (_) {
      if (mounted) {
        setState(
          () => _audioError = 'Could not open this saved recording. Try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _loadingAudio = false);
    }
  }

  Future<void> _toggleAudio() async {
    try {
      if (_player.playing) {
        await _player.pause();
        _stopMetronome();
      } else {
        if (_player.processingState == ProcessingState.completed) {
          await _player.seek(Duration.zero);
        }
        unawaited(
          _player.play().catchError((Object _) {
            if (mounted) {
              setState(
                () => _audioError = 'Audio playback stopped unexpectedly.',
              );
            }
          }),
        );
        if (_hasTempo) _startMetronome();
      }
    } catch (_) {
      if (mounted) {
        setState(() => _audioError = 'Audio playback could not start.');
      }
    }
  }

  void _startMetronome() {
    if (!_hasTempo) return;
    _metronome?.cancel();
    setState(() => _beat = 1);
    _playClick();
    _metronome = Timer.periodic(
      Duration(milliseconds: (60000 / _practiceBpm).round()),
      (_) {
        if (!mounted) return;
        setState(() => _beat = _beat % 4 + 1);
        _playClick();
      },
    );
  }

  void _stopMetronome() {
    _metronome?.cancel();
    _metronome = null;
    setState(() => _beat = 0);
  }

  void _updateTempo() {
    setState(() {});
    if (_metronome != null) {
      if (_hasTempo) {
        _startMetronome();
      } else {
        _stopMetronome();
      }
    }
    if (_loadedAudioName != null) {
      unawaited(
        _player.setSpeed(_speedPercent / 100).catchError((Object _) {
          if (mounted) {
            setState(() => _audioError = 'Could not change audio speed.');
          }
        }),
      );
    }
  }

  @override
  Widget build(BuildContext context) => ScreenScroll(
    children: [
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () => context.go('/practice'),
          icon: const Icon(LucideIcons.arrowLeft),
          label: const Text('Practice'),
        ),
      ),
      const ScreenTitle(title: 'Main practice', sub: 'Choose what to work on'),
      if (_activeChallenge case final challenge?) ...[
        Panel(
          tone: PanelTone.sage,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${challenge.title} · +${challenge.bonus} notes',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              IconButton(
                tooltip: 'Dismiss challenge',
                onPressed: () => setState(() => _challengeDismissed = true),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
      ],
      Panel(
        tone: PanelTone.plain,
        bordered: true,
        child: Row(
          children: [
            const Icon(LucideIcons.clock3),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Practice time  ${_elapsedSeconds ~/ 60}:${(_elapsedSeconds % 60).toString().padLeft(2, '0')}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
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
              'Personal audio feedback',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            const Text(
              'Listen for your sounding range and held-note steadiness. Audio is analyzed on this device and is not saved.',
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: _capturingAudio
                  ? _stopAudioCapture
                  : _startAudioCapture,
              icon: Icon(
                _capturingAudio ? LucideIcons.square : LucideIcons.mic,
              ),
              label: Text(
                _capturingAudio
                    ? 'Stop and review take'
                    : 'Start audio feedback',
              ),
            ),
            if (_captureError != null)
              Text(
                _captureError!,
                style: TextStyle(color: AppColors.destructive),
              ),
            if (_analysis != null) ...[
              const SizedBox(height: 8),
              Text(
                _analysis!.lowNote == null
                    ? 'Not enough clear notes detected yet.'
                    : 'Heard ${_analysis!.lowNote}–${_analysis!.highNote} · ${_analysis!.confidentFrameCount} clear note frames',
              ),
              for (final note in _analysis!.feedback)
                Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Text('• $note'),
                ),
            ],
          ],
        ),
      ),
      _focusCard(
        'Range',
        'Explore your comfortable low and high notes.',
        LucideIcons.moveVertical,
      ),
      const SizedBox(height: 10),
      _focusCard(
        'Fluency',
        'Build smooth scales, slurs, and articulation.',
        LucideIcons.audioLines,
      ),
      const SizedBox(height: 10),
      _focusCard(
        'Practice with music',
        'Work on a piece at a useful tempo.',
        LucideIcons.music2,
      ),
      const SizedBox(height: 16),
      if (_focus != 'Practice with music')
        Panel(
          tone: PanelTone.sage,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _focus == 'Range' ? 'Range exercise' : 'Fluency exercise',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                _focus == 'Range'
                    ? 'Start on a comfortable note. Move one note at a time, keeping your sound relaxed. Return to the middle of your range between attempts.'
                    : 'Choose an easy scale. Play it slowly and evenly, then repeat with slurs and clear tonguing.',
                style: TextStyle(color: AppColors.foreground),
              ),
            ],
          ),
        )
      else ...[
        Panel(
          tone: PanelTone.lilac,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your piece',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<LibraryTrack>(
                initialValue: _songSelected ? _song : null,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Choose from Library',
                ),
                items: [
                  for (final track in _availableTracks)
                    DropdownMenuItem(
                      value: track,
                      child: Text(track.name, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: (track) {
                  if (track == null) return;
                  setState(() {
                    _song = track;
                    _songSelected = true;
                    _customTitle.clear();
                    _customBpm.clear();
                    _speedPercent = 100;
                    _loadedAudioName = null;
                    _recordingReady = false;
                    _selectedRecordingId = null;
                    _attemptedRecordingId = null;
                  });
                  unawaited(_player.stop().catchError((Object _) {}));
                  _updateTempo();
                  _saveSettings();
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _customTitle,
                onChanged: (_) {
                  _updateTempo();
                  _saveTextSoon();
                },
                decoration: const InputDecoration(
                  labelText: 'Or enter your own piece',
                  hintText: 'Song title',
                ),
              ),
              if (_isCustom) ...[
                const SizedBox(height: 8),
                TextField(
                  controller: _customBpm,
                  keyboardType: TextInputType.number,
                  onChanged: (_) {
                    _updateTempo();
                    _saveTextSoon();
                  },
                  decoration: const InputDecoration(
                    labelText: 'Original tempo (bpm)',
                    helperText: 'Enter the tempo from your score',
                  ),
                ),
              ],
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _loadingAudio ? null : _pickAudio,
                icon: const Icon(LucideIcons.fileAudio),
                label: Text(
                  _loadingAudio
                      ? 'Opening audio…'
                      : 'Import your audio recording',
                ),
              ),
              ListenableBuilder(
                listenable: widget.store,
                builder: (context, _) {
                  final recordings = widget.store.recordings;
                  if (recordings.isEmpty) return const SizedBox.shrink();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 16),
                      Text(
                        'Your saved recordings',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      for (final recording in recordings)
                        Material(
                          color: Colors.transparent,
                          child: ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              recording.id == _selectedRecordingId
                                  ? LucideIcons.circleCheck
                                  : LucideIcons.fileAudio,
                            ),
                            title: Text(
                              recording.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onTap: _loadingAudio
                                ? null
                                : () => _openSavedRecording(recording),
                          ),
                        ),
                    ],
                  );
                },
              ),
              if (_loadedAudioName != null) ...[
                const SizedBox(height: 8),
                Text(
                  _loadedAudioName!,
                  style: TextStyle(color: AppColors.foreground),
                ),
                if (!_recordingReady && _audioError == null)
                  Text(
                    'Loading recording…',
                    style: TextStyle(color: AppColors.mutedForeground),
                  ),
                if (_recordingReady)
                  StreamBuilder<bool>(
                    stream: _player.playingStream,
                    initialData: _player.playing,
                    builder: (context, snapshot) => TextButton.icon(
                      onPressed: _toggleAudio,
                      icon: Icon(
                        snapshot.data == true
                            ? LucideIcons.pause
                            : LucideIcons.play,
                      ),
                      label: Text(
                        snapshot.data == true
                            ? (_hasTempo
                                  ? 'Pause song and click'
                                  : 'Pause song')
                            : (_hasTempo
                                  ? 'Play song with click'
                                  : 'Play song'),
                      ),
                    ),
                  ),
              ],
              if (_audioError != null)
                Text(
                  _audioError!,
                  style: TextStyle(color: AppColors.destructive),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Panel(
          tone: PanelTone.sage,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Practice tempo',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                _isCustom
                    ? (_hasTempo
                          ? 'Using the original tempo you entered for your piece.'
                          : 'Enter an original tempo between 40 and 240 bpm to match the click to your song.')
                    : _songSelected
                    ? 'Selected piece’s suggested tempo is ${_song.bpm} bpm.'
                    : 'Choose a piece to set its suggested tempo.',
                style: TextStyle(color: AppColors.mutedForeground),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  IconButton(
                    tooltip: 'Slow down',
                    onPressed: _speedPercent <= 50
                        ? null
                        : () {
                            _speedPercent -= 10;
                            _updateTempo();
                            _saveSettings();
                          },
                    icon: const Icon(LucideIcons.minus),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          _hasTempo ? '$_practiceBpm bpm' : '— bpm',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            color: AppColors.foreground,
                          ),
                        ),
                        Text(
                          '$_speedPercent% of original tempo',
                          style: TextStyle(color: AppColors.mutedForeground),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Speed up',
                    onPressed: _speedPercent >= 150
                        ? null
                        : () {
                            _speedPercent += 10;
                            _updateTempo();
                            _saveSettings();
                          },
                    icon: const Icon(LucideIcons.plus),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: !_hasTempo
                      ? null
                      : (_metronome == null ? _startMetronome : _stopMetronome),
                  icon: Icon(
                    _metronome == null ? LucideIcons.play : LucideIcons.pause,
                  ),
                  label: Text(
                    _metronome == null
                        ? 'Start metronome'
                        : 'Stop metronome · beat $_beat of 4',
                  ),
                ),
              ),
              const SizedBox(height: 6),
              ListenableBuilder(
                listenable: widget.store,
                builder: (context, _) => Material(
                  color: Colors.transparent,
                  child: SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Accent beat 1'),
                    subtitle: const Text(
                      'Play a higher click on the strong beat',
                    ),
                    value: widget.store.data.accentFirstBeat,
                    onChanged: (value) {
                      widget.store.save({'accentFirstBeat': value}).catchError((
                        Object _,
                      ) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Could not save the beat accent. Try again.',
                              ),
                            ),
                          );
                        }
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                !_hasTempo
                    ? 'The recording can play at this speed. Add its original BPM to enable a matching click.'
                    : (_loadedAudioName == null
                          ? 'The click follows your practice tempo. Import a recording to play the song at this speed.'
                          : 'The click and your imported recording both use this speed.'),
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.mutedForeground,
                ),
              ),
            ],
          ),
        ),
      ],
      const SizedBox(height: 16),
      FilledButton.icon(
        onPressed: _savingSession ? null : _logSession,
        icon: const Icon(LucideIcons.circleCheck),
        label: Text(_savingSession ? 'Saving…' : 'Save practice session'),
      ),
    ],
  );

  Widget _focusCard(String title, String description, IconData icon) {
    final selected = _focus == title;
    return Material(
      color: selected ? AppColors.lilacSoft : AppColors.card,
      borderRadius: BorderRadius.circular(18),
      child: ListTile(
        onTap: () {
          if (title != 'Practice with music') {
            _stopMetronome();
            unawaited(_player.pause().catchError((Object _) {}));
          }
          setState(() => _focus = title);
          _saveSettings();
        },
        leading: Icon(icon, color: AppColors.foreground),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(description),
        trailing: Icon(
          selected ? LucideIcons.circleCheck : LucideIcons.chevronRight,
          color: AppColors.foreground,
        ),
      ),
    );
  }

  Future<void> _startAudioCapture() async {
    setState(() {
      _capturingAudio = true;
      _captureError = null;
      _analysis = null;
      _analysisFrames.clear();
    });
    _stopMetronome();
    await _player.pause().catchError((Object _) {});
    try {
      await _audioCapture.start((frame) {
        if (!mounted || !_capturingAudio) return;
        if (_analysisFrames.length < 18000) _analysisFrames.add(frame);
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _capturingAudio = false;
          _captureError = error.toString().replaceFirst('Bad state: ', '');
        });
      }
    }
  }

  Future<void> _stopAudioCapture() async {
    await _audioCapture.stop();
    if (!mounted) return;
    setState(() {
      _capturingAudio = false;
      _analysis = PracticeAnalyzer.analyze(
        _analysisFrames,
        focus: _focus,
        goal: widget.store.data.goal,
      );
    });
  }
}
