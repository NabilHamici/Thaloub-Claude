import '../../domain/attempt/learning_records.dart';
import '../../domain/mastery/mastery.dart';
import '../../domain/progress/game_checkpoint.dart';
import '../../domain/progress/progress_models.dart';

/// Local storage for child profiles and learning progress (PDF §8.5, p24).
///
/// Two implementations share this contract and the same tests:
/// [SqliteProgressStore] (the real, on-device store) and
/// [MemoryProgressStore] (isolated QA / developer launches; never touches
/// the device database).
abstract class ProgressStore {
  /// True when data survives closing the app.
  bool get isPersistent;

  Future<List<ChildProfile>> profiles();

  Future<ChildProfile> createProfile({required String avatarKey, String? nickname});

  Future<String?> activeChildId();

  Future<void> setActiveChildId(String? childId);

  /// Closes every session that was still open (the app was killed or
  /// crashed) as `interrupted`. Returns how many were closed. Called once at
  /// launch, before anything else.
  Future<int> closeOpenSessionsAsInterrupted();

  /// Starts a play session of [stepId] for [childId]; returns its id.
  Future<String> startSession({required String childId, required String stepId});

  /// Ends an open session (no effect if it is already closed or belongs to
  /// another child).
  Future<void> endSession({required String childId, required String sessionId, required SessionOutcome outcome});

  /// Records [stepId] as completed in one transaction: the step record, the
  /// one-time path reward (granted at most once per child, policy and step),
  /// the session outcome, and removal of the step's checkpoint (a finished
  /// step never resumes half-way).
  Future<StepCompletion> completeStep({required String childId, required String stepId, String? sessionId, int? inGameStars});

  Future<ChildProgress> progress(String childId);

  /// Saves (replaces) the child's checkpoint for [stepId] — one per child,
  /// adventure, step and engine (PDF §9.3 Checkpoint, SAVE-01).
  Future<void> saveCheckpoint({required String childId, required String stepId, String? sessionId, required GameCheckpoint checkpoint});

  /// The child's checkpoint for [stepId], or null. A stored checkpoint that
  /// cannot be read is deleted (and logged) and null is returned.
  Future<GameCheckpoint?> loadCheckpoint({required String childId, required String stepId});

  /// Removes the child's checkpoint for [stepId] (e.g. a game refused it).
  Future<void> clearCheckpoint({required String childId, required String stepId});

  // —— Stage 3: attempts, learning events, reading evidence (PDF §9.3, §11) ——
  //
  // Session lifecycle events are written by the store itself, in the same
  // transaction as the change: `session_start` (startSession), `session_end`
  // (endSession / completeStep / closeOpenSessionsAsInterrupted, with the
  // outcome), `reward_granted` (completeStep, only when the star is new),
  // `checkpoint_save` (saveCheckpoint).

  /// Attempts this child already made on [promptId] in the current progress
  /// epoch (any session).
  Future<int> priorAttempts({required String childId, required String promptId});

  /// Saves an attempt (the epoch is the child's current one). Returns false
  /// if an attempt with the same session, prompt and sequence already exists
  /// (never a duplicate).
  Future<bool> recordAttempt(AttemptRecord attempt);

  /// Saves a learning / analytics event.
  Future<void> recordEvent(LearningEvent event);

  Future<List<AttemptRecord>> attempts(String childId);

  Future<List<LearningEvent>> events(String childId);

  /// Saves observer reading evidence. Returns false if the same child,
  /// probe, item and round is already recorded. Throws
  /// [InvalidRecordException] for an invalid kind, score or item.
  Future<bool> recordReadingEvidence(ReadingEvidence evidence);

  Future<List<ReadingEvidence>> readingEvidence(String childId);

  /// Replaces the child's Mastery rows (PDF p26) in the current epoch.
  Future<void> saveMastery(String childId, List<MasteryRecord> records);

  /// The child's Mastery rows (empty until first computed).
  Future<List<MasteryRecord>> mastery(String childId);

  /// Adult action. Clears the child's progress, rewards and checkpoints and
  /// raises the progress epoch. When [retainEvidence] is false (default
  /// choice) sessions, attempts, reading evidence and events are deleted as
  /// well; when true they are kept (the adult confirmed this explicitly).
  Future<void> resetLearningProgress(String childId, {required bool retainEvidence});

  /// Adult action. Deletes the profile and every record that belongs to it.
  Future<void> deleteChild(String childId);

  /// Row counts per table for one child.
  Future<ChildDataCounts> counts(String childId);

  Future<void> close();
}
