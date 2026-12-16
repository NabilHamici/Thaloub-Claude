import 'dart:convert';

import '../../domain/attempt/learning_records.dart';
import '../../domain/mastery/mastery.dart';
import '../../domain/progress/game_checkpoint.dart';
import '../../domain/progress/progress_ids.dart';
import '../../domain/progress/progress_models.dart';
import 'progress_store.dart';

class _Session {
  _Session(this.childId, this.stepId, this.epoch, this.startedAt);
  final String childId, stepId;
  final int epoch, startedAt;
  SessionOutcome? outcome;
}

/// An isolated, in-memory [ProgressStore] for developer launch flags
/// (`TRAIL=1` …), QA and widget tests. It never reads or writes the device
/// database, so nothing done here can reach a real child's progress.
///
/// Same rules as the SQLite store: one reward per child and step, replays
/// never move progress back, children are isolated.
class MemoryProgressStore implements ProgressStore {
  MemoryProgressStore({int Function()? now}) : _now = now ?? (() => DateTime.now().toUtc().millisecondsSinceEpoch);

  /// A store with one profile (active) whose first [completedSteps] steps
  /// are already done — built synchronously for developer launch flags.
  factory MemoryProgressStore.seeded({int completedSteps = 0}) {
    final MemoryProgressStore s = MemoryProgressStore();
    final ChildProfile p = s._addProfile('fox', null);
    s._active = p.childId;
    s.seedCompletedSync(p.childId, completedSteps);
    return s;
  }

  final int Function() _now;
  final Map<String, ChildProfile> _profiles = <String, ChildProfile>{};
  final Map<String, Map<String, StepRecord>> _steps = <String, Map<String, StepRecord>>{};
  final Map<String, Set<String>> _rewards = <String, Set<String>>{};
  final Map<String, _Session> _sessions = <String, _Session>{};
  String? _active;

  final List<(int, AttemptRecord)> _attempts = <(int, AttemptRecord)>[];
  final List<LearningEvent> _events = <LearningEvent>[];
  final Map<String, int> _eventEpoch = <String, int>{};
  final List<(int, ReadingEvidence)> _evidence = <(int, ReadingEvidence)>[];
  final Map<String, List<MasteryRecord>> _mastery = <String, List<MasteryRecord>>{};

  void _event(String name, {String? childId, String? sessionId, String? stepId, Map<String, Object?> payload = const <String, Object?>{}}) {
    final LearningEvent e = LearningEvent(
      eventId: newId(),
      name: name,
      occurredAt: _now(),
      childId: childId,
      sessionId: sessionId,
      stepId: stepId,
      engineId: stepId == null ? null : FathaIds.engineOf[stepId],
      payload: payload,
    );
    _events.add(e);
    if (childId != null && _profiles[childId] != null) {
      _eventEpoch[e.eventId] = _profiles[childId]!.progressEpoch;
    }
  }

  void _endEvent(String sessionId, _Session s) =>
      _event('session_end', childId: s.childId, sessionId: sessionId, stepId: s.stepId, payload: <String, Object?>{'outcome': s.outcome!.name, 'duration_ms': _now() - s.startedAt});

  /// Checkpoints as stored text (JSON), so the in-memory store sees the same
  /// serialisation as SQLite: child → step → (version, next, done, json).
  final Map<String, Map<String, (int, int, int, String)>> _checkpoints = <String, Map<String, (int, int, int, String)>>{};

  @override
  bool get isPersistent => false;

  ChildProfile _addProfile(String avatarKey, String? nickname) {
    final String? nick = nickname == null || nickname.trim().isEmpty ? null : nickname.trim();
    final ChildProfile p = ChildProfile(childId: newId(), avatarKey: avatarKey, nickname: nick, progressEpoch: 1, createdAt: _now() + _profiles.length);
    _profiles[p.childId] = p;
    return p;
  }

  ChildProfile _child(String childId) {
    final ChildProfile? p = _profiles[childId];
    if (p == null) {
      throw UnknownChildException(childId);
    }
    return p;
  }

  /// Synchronous QA seeding: marks the first [n] steps done (with their
  /// rewards). Never moves progress back.
  void seedCompletedSync(String childId, int n) {
    _child(childId);
    for (int i = 0; i < n.clamp(0, FathaIds.steps.length); i++) {
      _complete(childId, FathaIds.steps[i], null, null);
    }
  }

  /// The active child, synchronously (QA seeding).
  String? get activeSync => _active;

  @override
  Future<List<ChildProfile>> profiles() async {
    final List<ChildProfile> l = _profiles.values.toList()..sort((ChildProfile a, ChildProfile b) => a.createdAt.compareTo(b.createdAt));
    return l;
  }

  @override
  Future<ChildProfile> createProfile({required String avatarKey, String? nickname}) async => _addProfile(avatarKey, nickname);

  @override
  Future<String?> activeChildId() async => _active != null && _profiles.containsKey(_active) ? _active : null;

  @override
  Future<void> setActiveChildId(String? childId) async {
    if (childId != null) {
      _child(childId);
    }
    _active = childId;
  }

  @override
  Future<int> closeOpenSessionsAsInterrupted() async {
    int n = 0;
    for (final MapEntry<String, _Session> e in _sessions.entries) {
      if (e.value.outcome == null) {
        e.value.outcome = SessionOutcome.interrupted;
        _endEvent(e.key, e.value);
        n++;
      }
    }
    return n;
  }

  @override
  Future<String> startSession({required String childId, required String stepId}) async {
    final ChildProfile c = _child(childId);
    final String id = newId();
    _sessions[id] = _Session(childId, stepId, c.progressEpoch, _now());
    _event('session_start', childId: childId, sessionId: id, stepId: stepId);
    return id;
  }

  @override
  Future<void> endSession({required String childId, required String sessionId, required SessionOutcome outcome}) async {
    final _Session? s = _sessions[sessionId];
    if (s != null && s.childId == childId && s.outcome == null) {
      s.outcome = outcome;
      _endEvent(sessionId, s);
    }
  }

  StepCompletion _complete(String childId, String stepId, String? sessionId, int? inGameStars) {
    _child(childId);
    final int t = _now();
    final Map<String, StepRecord> m = _steps.putIfAbsent(childId, () => <String, StepRecord>{});
    final StepRecord? old = m[stepId];
    final int? best = inGameStars == null ? old?.bestInGameStars : (old?.bestInGameStars == null || inGameStars > old!.bestInGameStars! ? inGameStars : old.bestInGameStars);
    m[stepId] = StepRecord(
      stepId: stepId,
      timesCompleted: (old?.timesCompleted ?? 0) + 1,
      firstCompletedAt: old?.firstCompletedAt ?? t,
      lastCompletedAt: t,
      bestInGameStars: best,
    );
    final bool granted = _rewards.putIfAbsent(childId, () => <String>{}).add('${FathaIds.rewardPolicy}|${FathaIds.adventure}|$stepId');
    if (granted) {
      _event('reward_granted', childId: childId, sessionId: sessionId, stepId: stepId, payload: const <String, Object?>{'reward': 'path_star', 'policy': FathaIds.rewardPolicy});
    }
    if (sessionId != null) {
      final _Session? s = _sessions[sessionId];
      if (s != null && s.childId == childId && s.outcome == null) {
        s.outcome = SessionOutcome.completed;
        _endEvent(sessionId, s);
      }
    }
    _checkpoints[childId]?.remove(stepId);
    return StepCompletion(firstCompletion: old == null, rewardGranted: granted, pathStars: _rewards[childId]!.length);
  }

  @override
  Future<StepCompletion> completeStep({required String childId, required String stepId, String? sessionId, int? inGameStars}) async =>
      _complete(childId, stepId, sessionId, inGameStars);

  /// Synchronous read (QA seeding and first frames).
  ChildProgress progressSync(String childId) {
    _child(childId);
    return ChildProgress(
      steps: Map<String, StepRecord>.of(_steps[childId] ?? const <String, StepRecord>{}),
      pathStars: (_rewards[childId] ?? const <String>{}).length,
    );
  }

  List<ChildProfile> profilesSync() => _profiles.values.toList()..sort((ChildProfile a, ChildProfile b) => a.createdAt.compareTo(b.createdAt));

  @override
  Future<ChildProgress> progress(String childId) async => progressSync(childId);

  @override
  Future<void> saveCheckpoint({required String childId, required String stepId, String? sessionId, required GameCheckpoint checkpoint}) async {
    _child(childId);
    _checkpoints.putIfAbsent(childId, () => <String, (int, int, int, String)>{})[stepId] =
        (checkpoint.stateVersion, checkpoint.nextRound, checkpoint.roundsCompleted, jsonEncode(checkpoint.state));
    _event('checkpoint_save', childId: childId, sessionId: sessionId, stepId: stepId, payload: <String, Object?>{'next_round': checkpoint.nextRound, 'state_version': checkpoint.stateVersion});
  }

  @override
  Future<int> priorAttempts({required String childId, required String promptId}) async {
    final ChildProfile c = _child(childId);
    return _attempts.where(((int, AttemptRecord) x) => x.$2.childId == childId && x.$1 == c.progressEpoch && x.$2.promptId == promptId).length;
  }

  @override
  Future<bool> recordAttempt(AttemptRecord a) async {
    if (a.promptId.isEmpty || a.attemptSeq < 1 || a.hintCount < 0 || a.durationMs < 0 || (a.phase != 'training' && a.phase != 'independent')) {
      throw InvalidRecordException('attempt ${a.attemptId}');
    }
    final ChildProfile c = _child(a.childId);
    final _Session? s = _sessions[a.sessionId];
    if (s == null || s.childId != a.childId) {
      throw InvalidRecordException('attempt ${a.attemptId}: not this child\'s session');
    }
    if (_attempts.any(((int, AttemptRecord) x) => x.$2.attemptId == a.attemptId ||
        (x.$2.sessionId == a.sessionId && x.$2.promptId == a.promptId && x.$2.attemptSeq == a.attemptSeq))) {
      return false;
    }
    _attempts.add((c.progressEpoch, a));
    return true;
  }

  @override
  Future<void> recordEvent(LearningEvent e) async {
    if (e.childId != null) {
      _eventEpoch[e.eventId] = _child(e.childId!).progressEpoch;
    }
    _events.add(e);
  }

  @override
  Future<List<AttemptRecord>> attempts(String childId) async => <AttemptRecord>[
        for (final (int, AttemptRecord) x in _attempts)
          if (x.$2.childId == childId)
            AttemptRecord(
              attemptId: x.$2.attemptId, childId: x.$2.childId, sessionId: x.$2.sessionId, stepId: x.$2.stepId, engineId: x.$2.engineId, //
              promptId: x.$2.promptId, itemId: x.$2.itemId, attemptSeq: x.$2.attemptSeq, phase: x.$2.phase, choice: x.$2.choice,
              correct: x.$2.correct, isFirstAttempt: x.$2.isFirstAttempt, hintCount: x.$2.hintCount, durationMs: x.$2.durationMs,
              occurredAt: x.$2.occurredAt, progressEpoch: x.$1,
            ),
      ];

  @override
  Future<List<LearningEvent>> events(String childId) async => _events.where((LearningEvent e) => e.childId == childId).toList();

  @override
  Future<bool> recordReadingEvidence(ReadingEvidence e) async {
    if (!ReadingEvidence.kinds.contains(e.probeKind) || e.observerScore < 0 || e.observerScore > 2 || e.itemId.isEmpty || e.probeId.isEmpty || e.probeRound < 1) {
      throw InvalidRecordException('evidence ${e.evidenceId}');
    }
    final ChildProfile c = _child(e.childId);
    if (_evidence.any(((int, ReadingEvidence) x) =>
        x.$2.evidenceId == e.evidenceId || (x.$2.childId == e.childId && x.$2.probeId == e.probeId && x.$2.itemId == e.itemId && x.$2.probeRound == e.probeRound))) {
      return false;
    }
    _evidence.add((c.progressEpoch, e));
    _event('observer_score', childId: e.childId, sessionId: e.sessionId, payload: <String, Object?>{'probe': e.probeId, 'item': e.itemId, 'score': e.observerScore});
    return true;
  }

  @override
  Future<List<ReadingEvidence>> readingEvidence(String childId) async => <ReadingEvidence>[
        for (final (int, ReadingEvidence) x in _evidence)
          if (x.$2.childId == childId)
            ReadingEvidence(
              evidenceId: x.$2.evidenceId, childId: x.$2.childId, sessionId: x.$2.sessionId, probeId: x.$2.probeId, probeKind: x.$2.probeKind, //
              itemId: x.$2.itemId, probeRound: x.$2.probeRound, unseenVerified: x.$2.unseenVerified, observerScore: x.$2.observerScore,
              assistance: x.$2.assistance, durationMs: x.$2.durationMs, note: x.$2.note, recordedAt: x.$2.recordedAt, progressEpoch: x.$1,
            ),
      ];

  @override
  Future<GameCheckpoint?> loadCheckpoint({required String childId, required String stepId}) async {
    _child(childId);
    final (int, int, int, String)? c = _checkpoints[childId]?[stepId];
    if (c == null) {
      return null;
    }
    final Object? state = jsonDecode(c.$4);
    if (state is! Map<String, Object?>) {
      _checkpoints[childId]!.remove(stepId);
      return null;
    }
    return GameCheckpoint(stateVersion: c.$1, nextRound: c.$2, roundsCompleted: c.$3, state: state);
  }

  @override
  Future<void> clearCheckpoint({required String childId, required String stepId}) async {
    _checkpoints[childId]?.remove(stepId);
  }

  @override
  Future<void> saveMastery(String childId, List<MasteryRecord> records) async {
    _child(childId);
    _mastery[childId] = List<MasteryRecord>.of(records)..sort((MasteryRecord a, MasteryRecord b) => a.skillId.compareTo(b.skillId));
  }

  @override
  Future<List<MasteryRecord>> mastery(String childId) async => List<MasteryRecord>.of(_mastery[childId] ?? const <MasteryRecord>[]);

  @override
  Future<void> resetLearningProgress(String childId, {required bool retainEvidence}) async {
    final ChildProfile c = _child(childId);
    _mastery.remove(childId);
    _steps.remove(childId);
    _rewards.remove(childId);
    _checkpoints.remove(childId);
    if (!retainEvidence) {
      _sessions.removeWhere((String _, _Session s) => s.childId == childId);
      _attempts.removeWhere(((int, AttemptRecord) x) => x.$2.childId == childId);
      _events.removeWhere((LearningEvent e) => e.childId == childId);
      _evidence.removeWhere(((int, ReadingEvidence) x) => x.$2.childId == childId);
    }
    _profiles[childId] = ChildProfile(childId: c.childId, avatarKey: c.avatarKey, nickname: c.nickname, progressEpoch: c.progressEpoch + 1, createdAt: c.createdAt);
  }

  @override
  Future<void> deleteChild(String childId) async {
    _child(childId);
    _steps.remove(childId);
    _rewards.remove(childId);
    _checkpoints.remove(childId);
    _sessions.removeWhere((String _, _Session s) => s.childId == childId);
    _attempts.removeWhere(((int, AttemptRecord) x) => x.$2.childId == childId);
    _events.removeWhere((LearningEvent e) => e.childId == childId);
    _evidence.removeWhere(((int, ReadingEvidence) x) => x.$2.childId == childId);
    _mastery.remove(childId);
    _profiles.remove(childId);
    if (_active == childId) {
      _active = null;
    }
  }

  @override
  Future<ChildDataCounts> counts(String childId) async => ChildDataCounts(<String, int>{
        'child_profiles': _profiles.containsKey(childId) ? 1 : 0,
        'step_progress': (_steps[childId] ?? const <String, StepRecord>{}).length,
        'rewards': (_rewards[childId] ?? const <String>{}).length,
        'sessions': _sessions.values.where((_Session s) => s.childId == childId).length,
        'checkpoints': (_checkpoints[childId] ?? const <String, (int, int, int, String)>{}).length,
        'attempts': _attempts.where(((int, AttemptRecord) x) => x.$2.childId == childId).length,
        'events': _events.where((LearningEvent e) => e.childId == childId).length,
        'reading_evidence': _evidence.where(((int, ReadingEvidence) x) => x.$2.childId == childId).length,
        'mastery': (_mastery[childId] ?? const <MasteryRecord>[]).length,
      });

  /// Session outcome by id (tests).
  SessionOutcome? outcomeOf(String sessionId) => _sessions[sessionId]?.outcome;

  @override
  Future<void> close() async {}
}
