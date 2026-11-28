import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

import '../../auth/domain/auth_service.dart';
import '../domain/practice_analysis.dart';
import '../domain/practice_progression.dart';
import '../domain/practice_rewards.dart';

class PracticeSession {
  const PracticeSession({
    required this.id,
    required this.piece,
    required this.focus,
    required this.at,
    this.durationSeconds = 0,
    this.instrument = '',
    this.level = '',
    this.goal = '',
    this.warmup = '',
    this.bpm,
    this.speedPercent,
    this.recordingName = '',
    this.challengeId = '',
    this.analysis,
    this.pointsEarned = 0,
  });

  final String id;
  final String piece;
  final String focus;
  final DateTime at;
  final int durationSeconds;
  final String instrument;
  final String level;
  final String goal;
  final String warmup;
  final int? bpm;
  final int? speedPercent;
  final String recordingName;
  final String challengeId;
  final PracticeAnalysis? analysis;
  final int pointsEarned;

  factory PracticeSession.fromMap(String id, Map<String, dynamic> map) =>
      PracticeSession(
        id: id,
        piece: map['piece'] as String? ?? 'Practice',
        focus: map['focus'] as String? ?? 'Practice with music',
        at: (map['at'] as Timestamp?)?.toDate() ?? DateTime.now(),
        durationSeconds: (map['durationSeconds'] as num?)?.toInt() ?? 0,
        instrument: map['instrument'] as String? ?? '',
        level: map['level'] as String? ?? '',
        goal: map['goal'] as String? ?? '',
        warmup: map['warmup'] as String? ?? '',
        bpm: (map['bpm'] as num?)?.toInt(),
        speedPercent: (map['speedPercent'] as num?)?.toInt(),
        recordingName: map['recordingName'] as String? ?? '',
        challengeId: map['challengeId'] as String? ?? '',
        analysis: map['analysis'] is Map<String, dynamic>
            ? PracticeAnalysis.fromMap(map['analysis'] as Map<String, dynamic>)
            : null,
        pointsEarned: (map['pointsEarned'] as num?)?.toInt() ?? 0,
      );
}

class PracticeSessionDraft {
  const PracticeSessionDraft({
    required this.piece,
    required this.focus,
    required this.durationSeconds,
    required this.instrument,
    required this.level,
    required this.goal,
    required this.warmup,
    required this.speedPercent,
    this.bpm,
    this.recordingName = '',
    this.challengeId = '',
    this.analysis,
  });

  final String piece;
  final String focus;
  final int durationSeconds;
  final String instrument;
  final String level;
  final String goal;
  final String warmup;
  final int? bpm;
  final int speedPercent;
  final String recordingName;
  final String challengeId;
  final PracticeAnalysis? analysis;

  Map<String, dynamic> toMap() => {
    'piece': piece,
    'focus': focus,
    'durationSeconds': durationSeconds,
    'instrument': instrument,
    'level': level,
    'goal': goal,
    'warmup': warmup,
    'bpm': bpm,
    'speedPercent': speedPercent,
    'recordingName': recordingName,
    if (challengeId.isNotEmpty) 'challengeId': challengeId,
    if (analysis != null) 'analysis': analysis!.toMap(),
  };
}

class PracticeRecording {
  const PracticeRecording({
    required this.id,
    required this.name,
    required this.storagePath,
    required this.at,
    this.title = '',
    this.originalBpm = '',
    this.speedPercent = 100,
  });

  final String id;
  final String name;
  final String storagePath;
  final DateTime at;
  final String title;
  final String originalBpm;
  final int speedPercent;

  factory PracticeRecording.fromMap(String id, Map<String, dynamic> map) =>
      PracticeRecording(
        id: id,
        name: map['name'] as String? ?? 'Recording',
        storagePath: map['storagePath'] as String? ?? '',
        at: (map['at'] as Timestamp?)?.toDate() ?? DateTime.now(),
        title: map['title'] as String? ?? '',
        originalBpm: map['originalBpm'] as String? ?? '',
        speedPercent: map['speedPercent'] as int? ?? 100,
      );
}

class PracticePiece {
  const PracticePiece({
    required this.id,
    required this.name,
    required this.focus,
    required this.level,
    required this.bpm,
  });

  final String id;
  final String name;
  final String focus;
  final String level;
  final int bpm;

  factory PracticePiece.fromMap(String id, Map<String, dynamic> map) =>
      PracticePiece(
        id: id,
        name: map['name'] as String? ?? '',
        focus: map['focus'] as String? ?? 'Music practice',
        level: map['level'] as String? ?? '',
        bpm: (map['bpm'] as num?)?.toInt() ?? 100,
      );
}

class PracticeData {
  const PracticeData({
    this.darkMode = false,
    this.displayName = '',
    this.level = '',
    this.goal = '',
    this.selectedWarmup,
    this.warmupSearch = '',
    this.librarySearch = '',
    this.coolDownCompleted = const [],
    this.song = '',
    this.customTitle = '',
    this.customBpm = '',
    this.selectedRecordingId = '',
    this.selectedRecordingName = '',
    this.focus = 'Practice with music',
    this.speedPercent = 100,
    this.metronomeBpm = 100,
    this.accentFirstBeat = true,
    this.practiceToolMode = 'tuner',
    this.instrument = '',
    this.gardenNotes = 0,
    this.practicePoints = 0,
    this.completedSessionCount = 0,
    this.bestPracticeStreak = 0,
    this.progressionClaims = const [],
    this.gardenItemsOwned = const [],
    this.gardenPlacedItems = const [],
  });

  final bool darkMode;
  final String displayName;
  final String level;
  final String goal;
  final String? selectedWarmup;
  final String warmupSearch;
  final String librarySearch;
  final List<int> coolDownCompleted;
  final String song;
  final String customTitle;
  final String customBpm;
  final String selectedRecordingId;
  final String selectedRecordingName;
  final String focus;
  final int speedPercent;
  final int metronomeBpm;
  final bool accentFirstBeat;
  final String practiceToolMode;
  final String instrument;
  final int gardenNotes;
  final int practicePoints;
  final int completedSessionCount;
  final int bestPracticeStreak;
  final List<String> progressionClaims;
  final List<String> gardenItemsOwned;
  final List<String> gardenPlacedItems;

  bool get hasCompletedProfile =>
      displayName.trim().isNotEmpty &&
      instrument.trim().isNotEmpty &&
      level.trim().isNotEmpty &&
      goal.trim().isNotEmpty;

  factory PracticeData.fromMap(Map<String, dynamic>? map) {
    final data = map ?? const <String, dynamic>{};
    return PracticeData(
      darkMode: data['darkMode'] == true,
      displayName: data['displayName'] as String? ?? '',
      level: data['level'] as String? ?? '',
      goal: data['goal'] as String? ?? '',
      selectedWarmup: data['selectedWarmup'] as String?,
      warmupSearch: data['warmupSearch'] as String? ?? '',
      librarySearch: data['librarySearch'] as String? ?? '',
      coolDownCompleted: (data['coolDownCompleted'] as List<dynamic>? ?? [])
          .whereType<int>()
          .toList(),
      song: data['song'] as String? ?? '',
      customTitle: data['customTitle'] as String? ?? '',
      customBpm: data['customBpm'] as String? ?? '',
      selectedRecordingId: data['selectedRecordingId'] as String? ?? '',
      selectedRecordingName: data['selectedRecordingName'] as String? ?? '',
      focus: data['focus'] as String? ?? 'Practice with music',
      speedPercent: data['speedPercent'] as int? ?? 100,
      metronomeBpm: data['metronomeBpm'] as int? ?? 100,
      accentFirstBeat: data['accentFirstBeat'] as bool? ?? true,
      practiceToolMode: data['practiceToolMode'] as String? ?? 'tuner',
      instrument: data['instrument'] as String? ?? '',
      gardenNotes: (data['gardenNotes'] as num?)?.toInt() ?? 0,
      practicePoints: (data['practicePoints'] as num?)?.toInt() ?? 0,
      completedSessionCount:
          (data['completedSessionCount'] as num?)?.toInt() ?? 0,
      bestPracticeStreak: (data['bestPracticeStreak'] as num?)?.toInt() ?? 0,
      progressionClaims: (data['progressionClaims'] as List<dynamic>? ?? [])
          .whereType<String>()
          .toList(),
      gardenItemsOwned: (data['gardenItemsOwned'] as List<dynamic>? ?? [])
          .whereType<String>()
          .toList(),
      gardenPlacedItems: (data['gardenPlacedItems'] as List<dynamic>? ?? [])
          .whereType<String>()
          .toList(),
    );
  }

  Map<String, dynamic> toMap() => {
    'darkMode': darkMode,
    'displayName': displayName,
    'level': level,
    'goal': goal,
    'selectedWarmup': selectedWarmup,
    'warmupSearch': warmupSearch,
    'librarySearch': librarySearch,
    'coolDownCompleted': coolDownCompleted,
    'song': song,
    'customTitle': customTitle,
    'customBpm': customBpm,
    'selectedRecordingId': selectedRecordingId,
    'selectedRecordingName': selectedRecordingName,
    'focus': focus,
    'speedPercent': speedPercent,
    'metronomeBpm': metronomeBpm,
    'accentFirstBeat': accentFirstBeat,
    'practiceToolMode': practiceToolMode,
    'instrument': instrument,
    'gardenNotes': gardenNotes,
    'practicePoints': practicePoints,
    'completedSessionCount': completedSessionCount,
    'bestPracticeStreak': bestPracticeStreak,
    'progressionClaims': progressionClaims,
    'gardenItemsOwned': gardenItemsOwned,
    'gardenPlacedItems': gardenPlacedItems,
  };
}

abstract class PracticeStore extends ChangeNotifier {
  PracticeData get data;
  bool get hasCompletedProfile => data.hasCompletedProfile;
  List<PracticeSession> get sessions;
  List<PracticeRecording> get recordings;
  List<PracticePiece> get pieces;
  String? get error;
  bool get isLoaded;

  Future<void> save(Map<String, dynamic> fields);
  Future<int> logSession(PracticeSessionDraft draft);
  Future<PracticeRecording> addRecording({
    required String name,
    required Uint8List bytes,
    required String contentType,
  });
  Future<String> recordingUrl(PracticeRecording recording);
  Future<void> updateRecording(
    String id, {
    required String title,
    required String originalBpm,
    required int speedPercent,
  });
  Future<PracticePiece> addPiece({
    required String name,
    required String focus,
    required int bpm,
  });
  Future<void> placeGardenItem(String id);
  Future<void> purchaseGardenItem(String id, int cost);
}

class FirestorePracticeStore extends PracticeStore {
  FirestorePracticeStore(this._firestore, this._auth, this._storage) {
    _auth.addListener(_onAuthChanged);
    _onAuthChanged();
  }

  final FirebaseFirestore _firestore;
  final AuthService _auth;
  final FirebaseStorage _storage;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _userSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sessionsSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _recordingsSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _piecesSub;
  Timer? _loadTimeout;
  String? _uid;
  PracticeData _data = const PracticeData();
  PracticeData _confirmedData = const PracticeData();
  List<PracticeSession> _sessions = const [];
  List<PracticeRecording> _recordings = const [];
  List<PracticePiece> _pieces = const [];
  String? _error;
  bool _isLoaded = false;
  bool _creatingUser = false;

  @override
  PracticeData get data => _data;

  @override
  bool get hasCompletedProfile => _confirmedData.hasCompletedProfile;

  @override
  List<PracticeSession> get sessions => _sessions;

  @override
  List<PracticeRecording> get recordings => _recordings;

  @override
  List<PracticePiece> get pieces => _pieces;

  @override
  String? get error => _error;

  @override
  bool get isLoaded => _isLoaded;

  void _onAuthChanged() {
    final uid = _auth.uid;
    if (uid == _uid) return;
    _userSub?.cancel();
    _sessionsSub?.cancel();
    _recordingsSub?.cancel();
    _piecesSub?.cancel();
    _loadTimeout?.cancel();
    _uid = uid;
    _data = const PracticeData();
    _confirmedData = const PracticeData();
    _sessions = const [];
    _recordings = const [];
    _pieces = const [];
    _error = null;
    _isLoaded = uid == null;
    _creatingUser = false;
    notifyListeners();
    if (uid == null) return;

    final user = _firestore.collection('users').doc(uid);
    _loadTimeout = Timer(const Duration(seconds: 8), () {
      if (_uid != uid || _isLoaded) return;
      _error = 'Waiting for Firestore. Check your connection to load saved settings.';
      _isLoaded = true;
      notifyListeners();
    });
    _userSub = user
        .snapshots(includeMetadataChanges: true)
        .listen(
          (snapshot) {
            if (_uid != uid) return;
            if (!snapshot.exists && snapshot.metadata.isFromCache) return;
            _loadTimeout?.cancel();
            _data = PracticeData.fromMap(snapshot.data());
            if (!snapshot.metadata.hasPendingWrites) {
              _confirmedData = _data;
              _error = null;
            }
            _isLoaded = true;
            notifyListeners();
            if (!snapshot.exists && !_creatingUser) {
              _creatingUser = true;
              user
                  .set({
                    'email': _auth.email,
                    'createdAt': FieldValue.serverTimestamp(),
                  }, SetOptions(merge: true))
                  .catchError((Object error) {
                    if (_uid != uid) return;
                    _error = 'Could not create your practice profile: $error';
                    notifyListeners();
                  });
            }
          },
          onError: (Object error) {
            if (_uid != uid) return;
            _loadTimeout?.cancel();
            _error = 'Could not load your practice settings: $error';
            _isLoaded = true;
            notifyListeners();
          },
        );
    _sessionsSub = user
        .collection('sessions')
        .orderBy('at', descending: true)
        .snapshots()
        .listen(
          (snapshot) {
            if (_uid != uid) return;
            _sessions = snapshot.docs
                .map((doc) => PracticeSession.fromMap(doc.id, doc.data()))
                .toList();
            notifyListeners();
          },
          onError: (Object error) {
            if (_uid != uid) return;
            _error = 'Could not load your sessions: $error';
            notifyListeners();
          },
        );
    _recordingsSub = user
        .collection('recordings')
        .orderBy('at', descending: true)
        .snapshots()
        .listen(
          (snapshot) {
            if (_uid != uid) return;
            _recordings = snapshot.docs
                .map((doc) => PracticeRecording.fromMap(doc.id, doc.data()))
                .toList();
            notifyListeners();
          },
          onError: (Object error) {
            if (_uid != uid) return;
            _error = 'Could not load your recordings: $error';
            notifyListeners();
          },
        );
    _piecesSub = user
        .collection('pieces')
        .orderBy('name')
        .snapshots()
        .listen(
          (snapshot) {
            if (_uid != uid) return;
            _pieces = snapshot.docs
                .map((doc) => PracticePiece.fromMap(doc.id, doc.data()))
                .toList();
            notifyListeners();
          },
          onError: (Object error) {
            if (_uid != uid) return;
            _error = 'Could not load your pieces: $error';
            notifyListeners();
          },
        );
  }

  @override
  Future<void> save(Map<String, dynamic> fields) async {
    final uid = _uid;
    if (uid == null) throw StateError('Sign in to save your practice.');
    _data = PracticeData.fromMap({..._data.toMap(), ...fields});
    notifyListeners();
    try {
      await _firestore.collection('users').doc(uid).set({
        ...fields,
        'email': _auth.email,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      if (_uid == uid) {
        _confirmedData = PracticeData.fromMap({
          ..._confirmedData.toMap(),
          ...fields,
        });
        notifyListeners();
      }
    } catch (error) {
      if (_uid == uid) {
        final current = _data.toMap();
        final confirmed = _confirmedData.toMap();
        for (final entry in fields.entries) {
          final value = current[entry.key];
          final stillPending = value is List && entry.value is List
              ? listEquals(value, entry.value as List)
              : value == entry.value;
          if (stillPending) {
            current[entry.key] = confirmed[entry.key];
          }
        }
        _data = PracticeData.fromMap(current);
        _error = 'Could not save your changes: $error';
        notifyListeners();
      }
      rethrow;
    }
  }

  @override
  Future<int> logSession(PracticeSessionDraft draft) async {
    final uid = _uid;
    if (uid == null) throw StateError('Sign in to save your session.');
    final user = _firestore.collection('users').doc(uid);
    final session = user.collection('sessions').doc();
    final now = DateTime.now();
    final dayClaim = user
        .collection('rewardClaims')
        .doc('day-${_dateKey(now)}');
    final yesterday = now.subtract(const Duration(days: 1));
    final yesterdayClaim = user
        .collection('rewardClaims')
        .doc('day-${_dateKey(yesterday)}');
    final weekClaim = user
        .collection('rewardClaims')
        .doc('week-${_weekKey(now)}');
    final monthClaim = user
        .collection('rewardClaims')
        .doc('month-${now.year}-${now.month.toString().padLeft(2, '0')}');
    try {
      // Existing accounts may have sessions but no lifetime progression fields.
      // Load that history once if the sessions listener has not supplied it yet.
      var history = _sessions;
      if (_data.completedSessionCount == 0 && history.isEmpty) {
        final snapshot = await user.collection('sessions').get();
        history = snapshot.docs
            .map((doc) => PracticeSession.fromMap(doc.id, doc.data()))
            .toList();
      }
      final result = await _firestore.runTransaction<(int, int)>((
        transaction,
      ) async {
        final userSnapshot = await transaction.get(user);
        final today = await transaction.get(dayClaim);
        final previousDay = await transaction.get(yesterdayClaim);
        final thisWeek = await transaction.get(weekClaim);
        final thisMonth = await transaction.get(monthClaim);
        final userData = userSnapshot.data() ?? const <String, dynamic>{};
        final firstToday = !today.exists;
        final savedStreak = (userData['dailyStreak'] as num?)?.toInt();
        final lastDay = userData['lastPracticeDay'] as String?;
        var streak = 1;
        if (firstToday && previousDay.exists) {
          final previousStreak = lastDay == _dateKey(yesterday)
              ? savedStreak
              : (previousDay.data()?['streak'] as num?)?.toInt();
          // Older accounts have daily claims without a stored streak.
          final historicalStreak = PracticeRewards.previousDayStreak(
            history.map((session) => session.at.toLocal()),
            now,
          );
          streak =
              (previousStreak ??
                  (historicalStreak > 0 ? historicalStreak : 1)) +
              1;
        } else if (!firstToday) {
          streak = lastDay == _dateKey(now) && savedStreak != null
              ? savedStreak
              : (today.data()?['streak'] as num?)?.toInt() ??
                    PracticeRewards.previousDayStreak(
                          history.map((session) => session.at.toLocal()),
                          now,
                        ) +
                        1;
        }
        final earned = PracticeRewards.points(
          durationSeconds: draft.durationSeconds,
          firstToday: firstToday,
          firstThisWeek: !thisWeek.exists,
          firstThisMonth: !thisMonth.exists,
          dailyStreak: streak,
        );
        final priorPoints =
            (userData['practicePoints'] as num?)?.toInt() ??
            history.fold<int>(0, (total, item) => total + item.pointsEarned);
        final priorSessions =
            (userData['completedSessionCount'] as num?)?.toInt() ??
            history.length;
        final priorBest =
            (userData['bestPracticeStreak'] as num?)?.toInt() ??
            PracticeProgression.bestStreakFor(
              history.map((item) => item.at.toLocal()),
            );
        final progression = PracticeProgression(
          practicePoints: priorPoints + earned,
          sessions: priorSessions + 1,
          bestStreak: streak > priorBest ? streak : priorBest,
        );
        final previousLevel = PracticeProgression(
          practicePoints: priorPoints,
          sessions: priorSessions,
          bestStreak: priorBest,
        ).level;
        final claimed = (userData['progressionClaims'] as List<dynamic>? ?? [])
            .whereType<String>()
            .toSet();
        var milestoneBonus = 0;
        for (final milestone in PracticeProgression.milestones) {
          if (milestone.reached(progression) && claimed.add(milestone.id)) {
            milestoneBonus += milestone.bonus;
          }
        }
        final challenge = PracticeProgression.challenges
            .where((item) => item.id == draft.challengeId)
            .firstOrNull;
        final challengeCompleted =
            challenge != null &&
            previousLevel >= challenge.level &&
            challenge.completed(
              focus: draft.focus,
              durationSeconds: draft.durationSeconds,
              recordingName: draft.recordingName,
            ) &&
            claimed.add('challenge-${challenge.id}');
        if (challengeCompleted) milestoneBonus += challenge.bonus;
        final balance = (userData['gardenNotes'] as num?)?.toInt() ?? 0;
        transaction.set(session, {
          ...draft.toMap(),
          'at': FieldValue.serverTimestamp(),
          'pointsEarned': earned,
        });
        transaction.set(user, {
          'gardenNotes': balance + earned + milestoneBonus,
          'practicePoints': progression.practicePoints,
          'completedSessionCount': progression.sessions,
          'bestPracticeStreak': progression.bestStreak,
          'progressionClaims': claimed.toList(),
          'dailyStreak': streak,
          'lastPracticeDay': _dateKey(now),
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        if (!today.exists) {
          transaction.set(dayClaim, {
            'claimedAt': FieldValue.serverTimestamp(),
            'streak': streak,
          });
        }
        if (!thisWeek.exists) {
          transaction.set(weekClaim, {
            'claimedAt': FieldValue.serverTimestamp(),
          });
        }
        if (!thisMonth.exists) {
          transaction.set(monthClaim, {
            'claimedAt': FieldValue.serverTimestamp(),
          });
        }
        return (earned + milestoneBonus, balance + earned + milestoneBonus);
      });
      final points = result.$1;
      if (_uid == uid) {
        final balance = result.$2;
        _data = PracticeData.fromMap({
          ..._data.toMap(),
          'gardenNotes': _data.gardenNotes > balance
              ? _data.gardenNotes
              : balance,
        });
        _confirmedData = PracticeData.fromMap({
          ..._confirmedData.toMap(),
          'gardenNotes': _confirmedData.gardenNotes > balance
              ? _confirmedData.gardenNotes
              : balance,
        });
        notifyListeners();
      }
      return points;
    } catch (error) {
      if (_uid == uid) {
        _error = 'Could not save your session: $error';
        notifyListeners();
      }
      rethrow;
    }
  }

  @override
  Future<PracticeRecording> addRecording({
    required String name,
    required Uint8List bytes,
    required String contentType,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('Sign in to save a recording.');
    if (bytes.isEmpty || bytes.length > 25 * 1024 * 1024) {
      throw ArgumentError('Choose an audio recording up to 25 MB.');
    }
    final doc = _firestore
        .collection('users')
        .doc(uid)
        .collection('recordings')
        .doc();
    final path = 'users/$uid/recordings/${doc.id}';
    final ref = _storage.ref(path);
    try {
      await ref.putData(bytes, SettableMetadata(contentType: contentType));
      await doc.set({
        'name': name,
        'storagePath': path,
        'at': FieldValue.serverTimestamp(),
        'title': name.replaceFirst(RegExp(r'\.[^.]+$'), ''),
        'originalBpm': '',
        'speedPercent': 100,
      });
      return PracticeRecording(
        id: doc.id,
        name: name,
        storagePath: path,
        at: DateTime.now(),
        title: name.replaceFirst(RegExp(r'\.[^.]+$'), ''),
      );
    } catch (error) {
      try {
        await ref.delete();
      } catch (_) {}
      if (_uid == uid) {
        _error = 'Could not save your recording: $error';
        notifyListeners();
      }
      rethrow;
    }
  }

  @override
  Future<String> recordingUrl(PracticeRecording recording) async {
    final uid = _uid;
    if (uid == null ||
        !recording.storagePath.startsWith('users/$uid/recordings/')) {
      throw StateError('This recording is not available to this account.');
    }
    return _storage.ref(recording.storagePath).getDownloadURL();
  }

  @override
  Future<void> updateRecording(
    String id, {
    required String title,
    required String originalBpm,
    required int speedPercent,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('Sign in to save recording details.');
    try {
      await _firestore
          .collection('users')
          .doc(uid)
          .collection('recordings')
          .doc(id)
          .update({
            'title': title,
            'originalBpm': originalBpm,
            'speedPercent': speedPercent,
          });
    } catch (error) {
      if (_uid == uid) {
        _error = 'Could not save your recording details: $error';
        notifyListeners();
      }
      rethrow;
    }
  }

  @override
  Future<PracticePiece> addPiece({
    required String name,
    required String focus,
    required int bpm,
  }) async {
    final uid = _uid;
    if (uid == null) throw StateError('Sign in to save a piece.');
    final cleanName = name.trim();
    final cleanFocus = focus.trim();
    if (cleanName.isEmpty || cleanFocus.isEmpty || bpm < 40 || bpm > 240) {
      throw ArgumentError(
        'Enter a title, focus, and tempo from 40 to 240 BPM.',
      );
    }
    final doc = _firestore
        .collection('users')
        .doc(uid)
        .collection('pieces')
        .doc();
    final piece = PracticePiece(
      id: doc.id,
      name: cleanName,
      focus: cleanFocus,
      level: _data.level,
      bpm: bpm,
    );
    try {
      await doc.set({
        'name': piece.name,
        'focus': piece.focus,
        'level': piece.level,
        'bpm': piece.bpm,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return piece;
    } catch (error) {
      if (_uid == uid) {
        _error = 'Could not save your piece: $error';
        notifyListeners();
      }
      rethrow;
    }
  }

  @override
  Future<void> placeGardenItem(String id) async {
    if (!_data.gardenItemsOwned.contains(id)) {
      throw StateError('Unlock this garden decoration first.');
    }
    final placed = [..._data.gardenPlacedItems];
    if (placed.contains(id)) {
      placed.remove(id);
    } else {
      placed.add(id);
    }
    await save({'gardenPlacedItems': placed});
  }

  @override
  Future<void> purchaseGardenItem(String id, int cost) async {
    final uid = _uid;
    if (uid == null) throw StateError('Sign in to unlock a decoration.');
    final user = _firestore.collection('users').doc(uid);
    await _firestore.runTransaction<void>((transaction) async {
      final snapshot = await transaction.get(user);
      final data = snapshot.data() ?? const <String, dynamic>{};
      final owned = (data['gardenItemsOwned'] as List<dynamic>? ?? [])
          .whereType<String>()
          .toList();
      final balance = (data['gardenNotes'] as num?)?.toInt() ?? 0;
      if (owned.contains(id)) {
        throw StateError('You already own this decoration.');
      }
      if (balance < cost) {
        throw StateError('Practice to earn more music notes.');
      }
      transaction.set(user, {
        'gardenNotes': balance - cost,
        'gardenItemsOwned': [...owned, id],
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
    // The user document listener applies the authoritative post-transaction balance.
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    _userSub?.cancel();
    _sessionsSub?.cancel();
    _recordingsSub?.cancel();
    _piecesSub?.cancel();
    _loadTimeout?.cancel();
    super.dispose();
  }
}

/// Keeps widget tests independent from Firebase while exercising the same UI.
class MemoryPracticeStore extends PracticeStore {
  MemoryPracticeStore({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  PracticeData _data = const PracticeData();
  final List<PracticeSession> _sessions = [];
  final List<PracticeRecording> _recordings = [];
  final List<PracticePiece> _pieces = [];
  final Map<String, Uint8List> _recordingBytes = {};
  final Map<String, String> _recordingContentTypes = {};
  final Set<String> _rewardClaims = {};

  @override
  PracticeData get data => _data;

  @override
  List<PracticeSession> get sessions => List.unmodifiable(_sessions);

  @override
  List<PracticeRecording> get recordings => List.unmodifiable(_recordings);

  @override
  List<PracticePiece> get pieces => List.unmodifiable(_pieces);

  @override
  String? get error => null;

  @override
  bool get isLoaded => true;

  @override
  Future<void> save(Map<String, dynamic> fields) async {
    _data = PracticeData.fromMap({..._data.toMap(), ...fields});
    notifyListeners();
  }

  @override
  Future<int> logSession(PracticeSessionDraft draft) async {
    final now = _clock();
    final firstToday = _rewardClaims.add('day-${_dateKey(now)}');
    final firstThisWeek = _rewardClaims.add('week-${_weekKey(now)}');
    final firstThisMonth = _rewardClaims.add(
      'month-${now.year}-${now.month.toString().padLeft(2, '0')}',
    );
    final streak = firstToday
        ? PracticeRewards.previousDayStreak(
                _sessions.map((session) => session.at),
                now,
              ) +
              1
        : 0;
    final points = PracticeRewards.points(
      durationSeconds: draft.durationSeconds,
      firstToday: firstToday,
      firstThisWeek: firstThisWeek,
      firstThisMonth: firstThisMonth,
      dailyStreak: streak,
    );
    final progression = PracticeProgression(
      practicePoints: _data.practicePoints + points,
      sessions: _data.completedSessionCount + 1,
      bestStreak: streak > _data.bestPracticeStreak
          ? streak
          : _data.bestPracticeStreak,
    );
    final previousLevel = PracticeProgression(
      practicePoints: _data.practicePoints,
      sessions: _data.completedSessionCount,
      bestStreak: _data.bestPracticeStreak,
    ).level;
    final claimed = _data.progressionClaims.toSet();
    var milestoneBonus = 0;
    for (final milestone in PracticeProgression.milestones) {
      if (milestone.reached(progression) && claimed.add(milestone.id)) {
        milestoneBonus += milestone.bonus;
      }
    }
    final challenge = PracticeProgression.challenges
        .where((item) => item.id == draft.challengeId)
        .firstOrNull;
    final challengeCompleted =
        challenge != null &&
        previousLevel >= challenge.level &&
        challenge.completed(
          focus: draft.focus,
          durationSeconds: draft.durationSeconds,
          recordingName: draft.recordingName,
        ) &&
        claimed.add('challenge-${challenge.id}');
    if (challengeCompleted) milestoneBonus += challenge.bonus;
    _sessions.insert(
      0,
      PracticeSession(
        id: '${_sessions.length + 1}',
        piece: draft.piece,
        focus: draft.focus,
        at: now,
        durationSeconds: draft.durationSeconds,
        instrument: draft.instrument,
        level: draft.level,
        goal: draft.goal,
        warmup: draft.warmup,
        bpm: draft.bpm,
        speedPercent: draft.speedPercent,
        recordingName: draft.recordingName,
        challengeId: draft.challengeId,
        analysis: draft.analysis,
        pointsEarned: points,
      ),
    );
    _data = PracticeData.fromMap({
      ..._data.toMap(),
      'gardenNotes': _data.gardenNotes + points + milestoneBonus,
      'practicePoints': progression.practicePoints,
      'completedSessionCount': progression.sessions,
      'bestPracticeStreak': progression.bestStreak,
      'progressionClaims': claimed.toList(),
    });
    notifyListeners();
    return points + milestoneBonus;
  }

  @override
  Future<PracticeRecording> addRecording({
    required String name,
    required Uint8List bytes,
    required String contentType,
  }) async {
    final id = '${_recordings.length + 1}';
    final recording = PracticeRecording(
      id: id,
      name: name,
      storagePath: id,
      at: DateTime.now(),
      title: name.replaceFirst(RegExp(r'\.[^.]+$'), ''),
    );
    _recordings.insert(0, recording);
    _recordingBytes[id] = bytes;
    _recordingContentTypes[id] = contentType;
    notifyListeners();
    return recording;
  }

  @override
  Future<String> recordingUrl(PracticeRecording recording) async =>
      Uri.dataFromBytes(
        _recordingBytes[recording.id] ?? Uint8List(0),
        mimeType: _recordingContentTypes[recording.id] ?? 'audio/mpeg',
      ).toString();

  @override
  Future<void> updateRecording(
    String id, {
    required String title,
    required String originalBpm,
    required int speedPercent,
  }) async {
    final index = _recordings.indexWhere((recording) => recording.id == id);
    if (index < 0) return;
    final existing = _recordings[index];
    _recordings[index] = PracticeRecording(
      id: existing.id,
      name: existing.name,
      storagePath: existing.storagePath,
      at: existing.at,
      title: title,
      originalBpm: originalBpm,
      speedPercent: speedPercent,
    );
    notifyListeners();
  }

  @override
  Future<PracticePiece> addPiece({
    required String name,
    required String focus,
    required int bpm,
  }) async {
    final piece = PracticePiece(
      id: '${_pieces.length + 1}',
      name: name.trim(),
      focus: focus.trim(),
      level: _data.level,
      bpm: bpm,
    );
    _pieces.add(piece);
    notifyListeners();
    return piece;
  }

  @override
  Future<void> placeGardenItem(String id) async {
    if (!_data.gardenItemsOwned.contains(id)) {
      throw StateError('Unlock this garden decoration first.');
    }
    final placed = [..._data.gardenPlacedItems];
    if (placed.contains(id)) {
      placed.remove(id);
    } else {
      placed.add(id);
    }
    await save({'gardenPlacedItems': placed});
  }

  @override
  Future<void> purchaseGardenItem(String id, int cost) async {
    if (_data.gardenItemsOwned.contains(id)) {
      throw StateError('You already own this decoration.');
    }
    if (_data.gardenNotes < cost) {
      throw StateError('Practice to earn more music notes.');
    }
    await save({
      'gardenNotes': _data.gardenNotes - cost,
      'gardenItemsOwned': [..._data.gardenItemsOwned, id],
    });
  }
}

String _dateKey(DateTime value) =>
    '${value.year}${value.month.toString().padLeft(2, '0')}${value.day.toString().padLeft(2, '0')}';

String _weekKey(DateTime value) {
  final date = DateTime(value.year, value.month, value.day);
  final monday = date.subtract(Duration(days: date.weekday - 1));
  return _dateKey(monday);
}
