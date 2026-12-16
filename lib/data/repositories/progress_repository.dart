import 'package:flutter/foundation.dart';

import '../../domain/attempt/cold_read_probe.dart';
import '../../domain/attempt/learning_records.dart';
import '../../domain/mastery/mastery.dart';
import '../../domain/progress/game_checkpoint.dart';
import '../../domain/progress/progress_ids.dart';
import '../../domain/progress/progress_models.dart';
import '../content_pack/content_pack.dart';
import '../local_store/memory_progress_store.dart';
import '../local_store/progress_store.dart';
import 'session_recorder.dart';

/// The app's single entry point for profiles and progress. Keeps a cached,
/// listenable view of the active child so the path and Home can draw
/// synchronously; every change is written to the [store] first.
class ProgressRepository extends ChangeNotifier {
  ProgressRepository(this.store) : isQa = !store.isPersistent;

  /// An isolated QA repository (developer launch flags, widget tests): one
  /// active profile whose first [completedSteps] steps are done. Ready at
  /// once; never touches the device database.
  factory ProgressRepository.qa({int completedSteps = 0}) {
    final MemoryProgressStore s = MemoryProgressStore.seeded(completedSteps: completedSteps);
    final ProgressRepository r = ProgressRepository(s);
    r._profiles = s.profilesSync();
    r._active = r._profiles.first;
    r._progress = s.progressSync(r._active!.childId);
    r._ready = true;
    return r;
  }

  final ProgressStore store;

  /// True for the in-memory QA store.
  final bool isQa;

  bool _ready = false;
  List<ChildProfile> _profiles = const <ChildProfile>[];
  ChildProfile? _active;
  ChildProgress _progress = ChildProgress.empty;
  int interruptedAtLaunch = 0;

  bool get ready => _ready;
  List<ChildProfile> get profiles => List<ChildProfile>.unmodifiable(_profiles);

  /// The child playing now; null while the profile picker must be shown.
  ChildProfile? get activeChild => _active;
  ChildProgress get progress => _progress;

  /// Steps done in a row from the start (the current card is the next one).
  int get pathProgress => _progress.prefixDone(FathaIds.steps);
  int get pathStars => _progress.pathStars;
  bool isStepDone(int index) => index >= 0 && index < FathaIds.steps.length && _progress.isDone(FathaIds.steps[index]);

  /// Launch: close sessions left open by a killed app as `interrupted`, then
  /// choose the child — none: create the first profile; one: reopen it;
  /// several: leave [activeChild] null so the picker is shown.
  Future<void> init() async {
    interruptedAtLaunch = await store.closeOpenSessionsAsInterrupted();
    if (interruptedAtLaunch > 0) {
      debugPrint('[Progress] $interruptedAtLaunch interrupted session(s) closed at launch');
    }
    _profiles = await store.profiles();
    if (_profiles.isEmpty) {
      await store.createProfile(avatarKey: FathaIds.avatars.first);
      _profiles = await store.profiles();
    }
    _active = _profiles.length == 1 ? _profiles.first : null;
    await store.setActiveChildId(_active?.childId);
    await _reload();
    _ready = true;
    notifyListeners();
  }

  Future<void> _reload() async {
    _profiles = await store.profiles();
    if (_active != null) {
      _active = _profiles.where((ChildProfile p) => p.childId == _active!.childId).firstOrNull;
    }
    _progress = _active == null ? ChildProgress.empty : await store.progress(_active!.childId);
  }

  /// Developer flags only: make sure the first [n] steps are done in the QA
  /// store. Ignored (and logged) for the real store.
  void seedQaSync(int n) {
    if (!isQa || _active == null || n <= pathProgress) {
      if (!isQa && n > 0) {
        debugPrint('[Progress] ignoring launch progress $n: the real store is never seeded');
      }
      return;
    }
    final MemoryProgressStore s = store as MemoryProgressStore;
    s.seedCompletedSync(_active!.childId, n);
    _progress = s.progressSync(_active!.childId);
  }

  /// A step is being launched: open a session for it.
  Future<String?> beginStep(int index) async {
    final ChildProfile? c = _active;
    if (c == null) {
      return null;
    }
    return store.startSession(childId: c.childId, stepId: FathaIds.steps[index]);
  }

  /// The step's game reported completion: record it (and the one-time
  /// reward) before the path celebrates.
  Future<StepCompletion?> completeStep(int index, String? sessionId, {int? inGameStars}) async {
    final ChildProfile? c = _active;
    if (c == null) {
      return null;
    }
    final StepCompletion done = await store.completeStep(childId: c.childId, stepId: FathaIds.steps[index], sessionId: sessionId, inGameStars: inGameStars);
    _progress = await store.progress(c.childId);
    if (index == FathaIds.steps.length - 1) {
      // Training is over: the 48-hour review is scheduled from now.
      await refreshMastery();
    }
    notifyListeners();
    return done;
  }

  /// The active child's saved position in step [index], if any.
  Future<GameCheckpoint?> checkpointFor(int index) async {
    final ChildProfile? c = _active;
    if (c == null) {
      return null;
    }
    return store.loadCheckpoint(childId: c.childId, stepId: FathaIds.steps[index]);
  }

  /// A game reached a safe point in step [index]: save it for this child.
  Future<void> saveCheckpoint(int index, String? sessionId, GameCheckpoint checkpoint) async {
    final ChildProfile? c = _active;
    if (c == null) {
      return;
    }
    await store.saveCheckpoint(childId: c.childId, stepId: FathaIds.steps[index], sessionId: sessionId, checkpoint: checkpoint);
  }

  /// A game refused a checkpoint (unknown version, invalid state): drop it.
  Future<void> discardCheckpoint(int index) async {
    final ChildProfile? c = _active;
    if (c == null) {
      return;
    }
    debugPrint('[Progress] discarding checkpoint of ${FathaIds.steps[index]}');
    await store.clearCheckpoint(childId: c.childId, stepId: FathaIds.steps[index]);
  }

  /// The recorder for a launched step's session (attempts and learning
  /// events for the active child), or null without a child or session.
  SessionRecorder? recorderFor(int index, String? sessionId) {
    final ChildProfile? c = _active;
    if (c == null || sessionId == null) {
      return null;
    }
    return SessionRecorder(store: store, childId: c.childId, sessionId: sessionId, stepId: FathaIds.steps[index]);
  }

  /// The path was opened by the active child (`adventure_open`, PDF §11.1).
  Future<void> adventureOpened() async {
    final ChildProfile? c = _active;
    if (c == null) {
      return;
    }
    await store.recordEvent(LearningEvent(
      eventId: newId(),
      name: 'adventure_open',
      occurredAt: DateTime.now().toUtc().millisecondsSinceEpoch,
      childId: c.childId,
      payload: <String, Object?>{'adventure': FathaIds.adventure, 'progress': pathProgress},
    ));
  }

  /// Observer reading evidence for the active child (Stage 4 UI; PDF p14,
  /// §11.2). Returns false if it was already recorded.
  Future<bool> recordReadingEvidence(ReadingEvidence evidence) => store.recordReadingEvidence(evidence);

  /// Whether the active child has ever opened the path, which shows
  /// «رَسَمَ» (header, board, steps 8–9). A baseline cold read is only a
  /// cold read of an unseen word before that (PDF p28: not seen on screen;
  /// D-VOCAB-05), so it is refused afterwards.
  Future<bool> pathSeen() async {
    final ChildProfile? c = _active;
    if (c == null) {
      return false;
    }
    return (await store.events(c.childId)).any((LearningEvent e) => e.name == 'adventure_open');
  }

  /// Opens an adult cold-read session for the active child and writes
  /// `observer_open` (PDF §11.1). Returns null when there is no child, or
  /// when step 1 is already done: this probe is a baseline before the path,
  /// not a probe after the games.
  Future<String?> beginColdRead() async {
    final ChildProfile? c = _active;
    if (c == null || pathProgress > 0 || await pathSeen()) {
      return null;
    }
    final String sid = await store.startSession(childId: c.childId, stepId: FathaIds.observerStep);
    final int t = DateTime.now().toUtc().millisecondsSinceEpoch;
    await store.recordEvent(LearningEvent(
      eventId: newId(),
      name: 'observer_open',
      occurredAt: t,
      childId: c.childId,
      sessionId: sid,
      stepId: FathaIds.observerStep,
      engineId: 'observer',
      payload: const <String, Object?>{'probe': ColdReadProbe.id, 'item': ColdReadProbe.itemId, 'placement': 'before_step_1'},
    ));
    return sid;
  }

  /// Records the adult's score for the open cold-read and closes that
  /// session as completed. Does not write a training attempt. Returns false
  /// when this child already has this probe. Throws [InvalidRecordException]
  /// for a score outside 0–2.
  Future<bool> finishColdRead({
    required String sessionId,
    required int observerScore,
    required int durationMs,
    String? assistance,
    String? note,
  }) async {
    final ChildProfile? c = _active;
    if (c == null || pathProgress > 0 || await pathSeen()) {
      return false;
    }
    final bool added = await store.recordReadingEvidence(ReadingEvidence(
      evidenceId: newId(),
      childId: c.childId,
      sessionId: sessionId,
      probeId: ColdReadProbe.id,
      probeKind: ColdReadProbe.kind,
      itemId: ColdReadProbe.itemId,
      unseenVerified: true,
      observerScore: observerScore,
      recordedAt: DateTime.now().toUtc().millisecondsSinceEpoch,
      assistance: observerScore == 1 ? _clip(assistance) : null,
      durationMs: durationMs < 0 ? 0 : durationMs,
      note: _clip(note),
    ));
    if (added) {
      await store.endSession(childId: c.childId, sessionId: sessionId, outcome: SessionOutcome.completed);
      await refreshMastery();
    }
    return added;
  }

  /// Records the adult's 0/1/2 score for the independent reading in step 9
  /// ([PostTrainingReadProbe]), with `observer_open` before it. Returns
  /// false without a child or when this child already has it (never twice).
  /// Not a training attempt.
  Future<bool> recordIndependentRead({
    required String? sessionId,
    required int observerScore,
    required int durationMs,
    String? assistance,
    String? note,
  }) async {
    final ChildProfile? c = _active;
    if (c == null) {
      return false;
    }
    final int t = DateTime.now().toUtc().millisecondsSinceEpoch;
    final bool done = (await store.readingEvidence(c.childId)).any((ReadingEvidence e) => e.probeId == PostTrainingReadProbe.id);
    if (done) {
      return false;
    }
    await store.recordEvent(LearningEvent(
      eventId: newId(),
      name: 'observer_open',
      occurredAt: t,
      childId: c.childId,
      sessionId: sessionId,
      stepId: FathaIds.steps.last,
      engineId: 'observer',
      payload: const <String, Object?>{'probe': PostTrainingReadProbe.id, 'item': PostTrainingReadProbe.itemId, 'placement': 'after_game4_before_meaning'},
    ));
    final bool added = await store.recordReadingEvidence(ReadingEvidence(
      evidenceId: newId(),
      childId: c.childId,
      sessionId: sessionId,
      probeId: PostTrainingReadProbe.id,
      probeKind: PostTrainingReadProbe.kind,
      itemId: PostTrainingReadProbe.itemId,
      probeRound: PostTrainingReadProbe.round,
      unseenVerified: false,
      observerScore: observerScore,
      recordedAt: t,
      assistance: observerScore == 1 ? _clip(assistance) : null,
      durationMs: durationMs < 0 ? 0 : durationMs,
      note: _clip(note),
    ));
    if (added) {
      await refreshMastery();
    }
    return added;
  }

  // ------------------------------------------------------------ mastery

  /// When the active child first finished step 9 (the end of training), or
  /// null.
  int? get trainingDoneAt => _progress.steps[FathaIds.steps.last]?.firstCompletedAt;

  /// Recomputes and saves the active child's Mastery rows from observer
  /// evidence only (PDF p24, p26). Gameplay never changes them.
  Future<List<MasteryRecord>> refreshMastery() async {
    final ChildProfile? c = _active;
    if (c == null) {
      return const <MasteryRecord>[];
    }
    final List<MasteryRecord> rows = MasteryRules.compute(await store.readingEvidence(c.childId), trainingDoneAt: trainingDoneAt);
    await store.saveMastery(c.childId, rows);
    return rows;
  }

  /// The active child's 48-hour review status at [now] (epoch ms).
  Future<RetentionStatus?> retentionStatus({int? now}) async {
    final ChildProfile? c = _active;
    if (c == null) {
      return null;
    }
    return MasteryRules.status(
      await store.readingEvidence(c.childId),
      trainingDoneAt: trainingDoneAt,
      now: now ?? DateTime.now().toUtc().millisecondsSinceEpoch,
      transferAvailable: ContentCatalog.fatha.transferWords.isNotEmpty,
    );
  }

  /// Opens an adult 48-hour review session (only when due or overdue) and
  /// writes `observer_open`. Returns null otherwise.
  Future<String?> beginRetentionReview({int? now}) async {
    final ChildProfile? c = _active;
    final RetentionStatus? st = await retentionStatus(now: now);
    if (c == null || st == null || !st.canAdminister) {
      return null;
    }
    final String sid = await store.startSession(childId: c.childId, stepId: FathaIds.observerStep);
    await store.recordEvent(LearningEvent(
      eventId: newId(),
      name: 'observer_open',
      occurredAt: now ?? DateTime.now().toUtc().millisecondsSinceEpoch,
      childId: c.childId,
      sessionId: sid,
      stepId: FathaIds.observerStep,
      engineId: 'observer',
      payload: <String, Object?>{'probe': RetentionProbe.id, 'state': st.state.name, 'remaining': st.remaining},
    ));
    return sid;
  }

  /// Records the adult's 0/1/2 score for one review item. Saved one item at
  /// a time, so leaving part-way keeps what was scored (resume). Returns
  /// false when the item is not in the review, already scored, or the
  /// review is not due. Closes the session when the last item is scored.
  Future<bool> scoreRetentionItem({
    required String sessionId,
    required String itemId,
    required int observerScore,
    required int durationMs,
    String? assistance,
    String? note,
    int? now,
  }) async {
    final ChildProfile? c = _active;
    final int t = now ?? DateTime.now().toUtc().millisecondsSinceEpoch;
    final RetentionStatus? st = await retentionStatus(now: t);
    if (c == null || st == null || !st.canAdminister || !st.remaining.contains(itemId)) {
      return false;
    }
    final bool added = await store.recordReadingEvidence(ReadingEvidence(
      evidenceId: newId(),
      childId: c.childId,
      sessionId: sessionId,
      probeId: RetentionProbe.id,
      probeKind: RetentionProbe.kind,
      itemId: itemId,
      probeRound: RetentionProbe.round,
      // The letters were seen in training: a retention probe, not an
      // unseen-word cold read.
      unseenVerified: false,
      observerScore: observerScore,
      recordedAt: t,
      assistance: observerScore == 1 ? _clip(assistance) : null,
      durationMs: durationMs < 0 ? 0 : durationMs,
      note: _clip(note),
    ));
    if (!added) {
      return false;
    }
    await store.recordEvent(LearningEvent(
      eventId: newId(),
      name: 'retention_item',
      occurredAt: t,
      childId: c.childId,
      sessionId: sessionId,
      stepId: FathaIds.observerStep,
      engineId: 'observer',
      payload: <String, Object?>{'item': itemId, 'skill': Skills.ofItem(itemId), 'score': observerScore, 'hours_after_training': ((t - (trainingDoneAt ?? t)) / 3600000).toStringAsFixed(1), 'overdue': st.state == RetentionState.overdue},
    ));
    if (st.remaining.length == 1) {
      await store.endSession(childId: c.childId, sessionId: sessionId, outcome: SessionOutcome.completed);
    }
    await refreshMastery();
    return true;
  }

  static String? _clip(String? raw) {
    final String t = (raw ?? '').trim();
    if (t.isEmpty) {
      return null;
    }
    if (t.length > 240) {
      throw const InvalidRecordException('note longer than 240');
    }
    return t;
  }

  /// The child left the step without finishing it.
  Future<void> abandonStep(String? sessionId) async {
    final ChildProfile? c = _active;
    if (c == null || sessionId == null) {
      return;
    }
    await store.endSession(childId: c.childId, sessionId: sessionId, outcome: SessionOutcome.abandoned);
  }

  /// Adult-protected: play as another child.
  Future<void> selectChild(String childId) async {
    await store.setActiveChildId(childId);
    _active = _profiles.firstWhere((ChildProfile p) => p.childId == childId);
    await _reload();
    notifyListeners();
  }

  /// Adult-protected: add a child profile (it does not become active).
  Future<ChildProfile> addChild({required String avatarKey, String? nickname}) async {
    final ChildProfile p = await store.createProfile(avatarKey: avatarKey, nickname: nickname);
    await _reload();
    notifyListeners();
    return p;
  }

  /// Adult-protected: clear one child's learning progress.
  Future<void> resetLearning(String childId, {required bool retainEvidence}) async {
    await store.resetLearningProgress(childId, retainEvidence: retainEvidence);
    await _reload();
    if (_active?.childId == childId) {
      // Mastery is derived: recompute it (kept evidence, no training yet).
      await refreshMastery();
    }
    notifyListeners();
  }

  /// Adult-protected: delete a child and all of its data. Afterwards the
  /// launch rule applies again (no profiles → a new first profile; one →
  /// it; several → the picker if the deleted child was the active one).
  Future<void> deleteChild(String childId) async {
    final bool wasActive = _active?.childId == childId;
    await store.deleteChild(childId);
    _profiles = await store.profiles();
    if (_profiles.isEmpty) {
      await store.createProfile(avatarKey: FathaIds.avatars.first);
      _profiles = await store.profiles();
    }
    if (wasActive || _active == null) {
      _active = _profiles.length == 1 ? _profiles.first : null;
      await store.setActiveChildId(_active?.childId);
    }
    await _reload();
    notifyListeners();
  }

  Future<ChildDataCounts> counts(String childId) => store.counts(childId);
}
