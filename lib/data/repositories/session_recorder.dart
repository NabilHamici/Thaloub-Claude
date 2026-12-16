import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/analytics/learning_events.dart';
import '../../domain/attempt/learning_records.dart';
import '../../domain/progress/progress_ids.dart';
import '../local_store/progress_store.dart';

class _Prompt {
  _Prompt(this.openedAt, this.item);
  final int openedAt;
  final String? item;
  int hints = 0, seq = 0;
  int? lastAt;
  String? lastChoice;
}

/// Records what one play session of one step reports (PDF Attempt p25,
/// events p10–13 and §11.1 p28) for one child — the [LearningEventSink] a
/// game is given by the path.
///
/// - Every record gets a device-generated id and a UTC timestamp, the child
///   and the session.
/// - **First attempt** = no earlier attempt by this child on the prompt in
///   the current progress epoch, in any session (an interruption or a replay
///   never makes a prompt "first" again; a reset does).
/// - `hint_count` = hints shown for the prompt in this session before the
///   attempt; `duration_ms` = from the prompt opening to the attempt.
/// - The same choice on the same prompt within [doubleTapMs] is a double tap
///   and is not recorded twice (TAP-01).
/// - Writes are queued in order (no lost or duplicated sequence numbers).
/// - Every in-game attempt is `training` (PDF p15, §11.4): games never
///   produce reading evidence.
class SessionRecorder implements LearningEventSink {
  SessionRecorder({required this.store, required this.childId, required this.sessionId, required this.stepId, int Function()? now})
      : _now = now ?? (() => DateTime.now().toUtc().millisecondsSinceEpoch);

  final ProgressStore store;
  final String childId, sessionId, stepId;
  final int Function() _now;

  static const int doubleTapMs = 300;

  String get engineId => FathaIds.engineOf[stepId] ?? 'unknown';

  final Map<String, _Prompt> _prompts = <String, _Prompt>{};
  Future<void> _queue = Future<void>.value();

  /// Attempts recorded (and dropped as double taps) — tests and logs.
  int recorded = 0, droppedDoubleTaps = 0;

  void _enqueue(Future<void> Function() job) {
    _queue = _queue.then((_) => job()).catchError((Object e) {
      debugPrint('[Recorder] could not save: $e');
    });
  }

  /// Completes when everything reported so far is saved.
  Future<void> flush() => _queue;

  void _write(String name, Map<String, Object?> payload) {
    final LearningEvent e = LearningEvent(
      eventId: newId(),
      name: name,
      occurredAt: _now(),
      childId: childId,
      sessionId: sessionId,
      stepId: stepId,
      engineId: engineId,
      payload: payload,
    );
    _enqueue(() => store.recordEvent(e));
  }

  _Prompt _open(String promptId, {String? item}) => _prompts.putIfAbsent(promptId, () => _Prompt(_now(), item));

  @override
  void prompt(String promptId, {String? item}) {
    if (_prompts.containsKey(promptId)) {
      return; // asked again (e.g. "listen again"): the prompt is already open
    }
    _open(promptId, item: item);
    _write('prompt_played', <String, Object?>{'prompt': promptId, if (item != null) 'item': item});
  }

  @override
  void hint(String promptId, {String kind = 'idle'}) {
    final _Prompt p = _open(promptId);
    p.hints++;
    _write('hint_shown', <String, Object?>{'prompt': promptId, 'kind': kind, 'n': p.hints});
  }

  @override
  void attempt(String promptId, {required String choice, required bool correct}) {
    final _Prompt p = _open(promptId);
    final int t = _now();
    if (p.lastAt != null && t - p.lastAt! < doubleTapMs && p.lastChoice == choice) {
      droppedDoubleTaps++;
      return;
    }
    p.lastAt = t;
    p.lastChoice = choice;
    p.seq++;
    final int seq = p.seq, hints = p.hints, duration = t - p.openedAt;
    recorded++;
    _enqueue(() async {
      final int before = await store.priorAttempts(childId: childId, promptId: promptId);
      final bool first = before == 0;
      await store.recordAttempt(AttemptRecord(
        attemptId: newId(),
        childId: childId,
        sessionId: sessionId,
        stepId: stepId,
        engineId: engineId,
        promptId: promptId,
        itemId: p.item,
        attemptSeq: seq,
        choice: choice,
        correct: correct,
        isFirstAttempt: first,
        hintCount: hints,
        durationMs: duration,
        occurredAt: t,
      ));
      final Map<String, Object?> pl = <String, Object?>{'prompt': promptId, 'choice': choice, 'seq': seq, 'hints': hints, 'duration_ms': duration};
      if (first) {
        await store.recordEvent(LearningEvent(eventId: newId(), name: 'first_attempt', occurredAt: t, childId: childId, sessionId: sessionId, stepId: stepId, engineId: engineId, payload: <String, Object?>{...pl, 'correct': correct}));
      }
      await store.recordEvent(LearningEvent(eventId: newId(), name: correct ? 'attempt_correct' : 'attempt_wrong', occurredAt: t, childId: childId, sessionId: sessionId, stepId: stepId, engineId: engineId, payload: pl));
    });
  }

  @override
  void event(String name, [Map<String, Object?> payload = const <String, Object?>{}]) => _write(name, payload);
}
