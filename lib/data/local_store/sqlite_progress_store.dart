import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../../domain/attempt/learning_records.dart';
import '../../domain/mastery/mastery.dart';
import '../../domain/progress/game_checkpoint.dart';
import '../../domain/progress/progress_ids.dart';
import '../../domain/progress/progress_models.dart';
import 'migrations.dart';
import 'progress_store.dart';

/// The stored database was written by a newer app version.
class NewerSchemaException implements Exception {
  const NewerSchemaException(this.found, this.supported);
  final int found, supported;
  @override
  String toString() => 'NewerSchemaException(found $found, supported $supported)';
}

/// The stored database failed its integrity check.
class CorruptStoreException implements Exception {
  const CorruptStoreException(this.detail);
  final String detail;
  @override
  String toString() => 'CorruptStoreException($detail)';
}

/// What happened when the store was opened.
class StoreRecovery {
  const StoreRecovery({required this.reason, required this.movedTo, required this.at});
  final String reason;
  final String movedTo;
  final int at;
}

/// The on-device progress store: SQLite with migrations, transactions,
/// unique keys and foreign keys (PDF §8.5, p24).
class SqliteProgressStore implements ProgressStore {
  SqliteProgressStore._(this._db, this._now, this.recovery);

  final Database _db;
  final int Function() _now;

  /// Set when the previous database could not be used and was moved aside
  /// (never deleted).
  final StoreRecovery? recovery;

  @visibleForTesting
  Database get db => _db;

  static int _clock() => DateTime.now().toUtc().millisecondsSinceEpoch;

  /// Opens (or creates) the database at [path]. If the file is unreadable,
  /// fails its integrity check, or was written by a newer schema, it is
  /// renamed to `<path>.corrupt-<time>` (with its journal files) and a fresh
  /// database is created; the app never crashes over stored data.
  static Future<SqliteProgressStore> open({
    required DatabaseFactory factory,
    required String path,
    List<Migration> migrations = kMigrations,
    int Function()? now,
  }) async {
    final int Function() clock = now ?? _clock;
    try {
      return SqliteProgressStore._(await _openChecked(factory, path, migrations), clock, null);
    } catch (e) {
      if (path == inMemoryDatabasePath) {
        rethrow;
      }
      final String reason = e is NewerSchemaException ? 'newer_schema' : (e is CorruptStoreException ? 'integrity' : 'unreadable');
      final int at = clock();
      final String movedTo = '$path.corrupt-$at';
      debugPrint('[ProgressStore] cannot use $path ($e); moving it to $movedTo');
      for (final String suffix in <String>['', '-journal', '-wal', '-shm']) {
        final File f = File('$path$suffix');
        if (f.existsSync()) {
          f.renameSync('$movedTo$suffix');
        }
      }
      final Database db = await _openChecked(factory, path, migrations);
      final StoreRecovery rec = StoreRecovery(reason: reason, movedTo: movedTo, at: at);
      await db.insert('app_meta', <String, Object?>{
        'key': 'last_recovery',
        'value': jsonEncode(<String, Object?>{'reason': reason, 'moved_to': movedTo, 'at': at}),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      return SqliteProgressStore._(db, clock, rec);
    }
  }

  static Future<Database> _openChecked(DatabaseFactory factory, String path, List<Migration> migrations) async {
    Database? db;
    try {
      db = await factory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: migrations.length,
          onConfigure: (Database d) => d.execute('PRAGMA foreign_keys = ON'),
          onCreate: (Database d, int v) => _migrate(d, migrations, 0, v),
          onUpgrade: (Database d, int from, int to) => _migrate(d, migrations, from, to),
          onDowngrade: (Database d, int from, int to) => throw NewerSchemaException(from, to),
        ),
      );
      final List<Map<String, Object?>> check = await db.rawQuery('PRAGMA quick_check');
      final Object? result = check.isEmpty ? null : check.first.values.first;
      if (result != 'ok') {
        throw CorruptStoreException('$result');
      }
      final Database ready = db;
      if (await _meta(ready, 'device_install_id') == null) {
        await ready.insert('app_meta', <String, Object?>{'key': 'device_install_id', 'value': newId()});
      }
      return ready;
    } catch (_) {
      try {
        await db?.close();
      } catch (_) {}
      rethrow;
    }
  }

  static Future<void> _migrate(Database db, List<Migration> migrations, int from, int to) async {
    for (int v = from; v < to; v++) {
      for (final String sql in migrations[v]) {
        await db.execute(sql);
      }
    }
  }

  static Future<String?> _meta(DatabaseExecutor db, String key) async {
    final List<Map<String, Object?>> r = await db.query('app_meta', columns: <String>['value'], where: 'key = ?', whereArgs: <Object?>[key]);
    return r.isEmpty ? null : r.first['value'] as String?;
  }

  /// Schema version on disk.
  Future<int> schemaVersion() => _db.getVersion();

  @override
  bool get isPersistent => true;

  Map<String, Object?> _stamp(int t) => <String, Object?>{'created_at': t, 'updated_at': t, 'revision': 1, 'sync_state': 'local'};

  static ChildProfile? _profileFrom(Map<String, Object?> r) {
    final Object? id = r['child_id'], avatar = r['avatar_key'], epoch = r['progress_epoch'], created = r['created_at'], nick = r['nickname'];
    if (id is! String || avatar is! String || epoch is! int || created is! int || (nick != null && nick is! String)) {
      debugPrint('[ProgressStore] skipping unreadable profile row $r');
      return null;
    }
    return ChildProfile(childId: id, avatarKey: avatar, nickname: nick as String?, progressEpoch: epoch, createdAt: created);
  }

  Future<ChildProfile> _child(DatabaseExecutor db, String childId) async {
    final List<Map<String, Object?>> r = await db.query('child_profiles', where: 'child_id = ?', whereArgs: <Object?>[childId]);
    final ChildProfile? p = r.isEmpty ? null : _profileFrom(r.first);
    if (p == null) {
      throw UnknownChildException(childId);
    }
    return p;
  }

  @override
  Future<List<ChildProfile>> profiles() async {
    final List<Map<String, Object?>> rows = await _db.query('child_profiles', orderBy: 'created_at, child_id');
    return rows.map(_profileFrom).whereType<ChildProfile>().toList();
  }

  @override
  Future<ChildProfile> createProfile({required String avatarKey, String? nickname}) async {
    final int t = _now();
    final String id = newId();
    final String? nick = nickname == null || nickname.trim().isEmpty ? null : nickname.trim();
    await _db.insert('child_profiles', <String, Object?>{
      'child_id': id,
      'avatar_key': avatarKey,
      'nickname': nick,
      'progress_epoch': 1,
      ..._stamp(t),
    });
    return ChildProfile(childId: id, avatarKey: avatarKey, nickname: nick, progressEpoch: 1, createdAt: t);
  }

  @override
  Future<String?> activeChildId() async {
    final String? id = await _meta(_db, 'active_child_id');
    if (id == null || id.isEmpty) {
      return null;
    }
    final List<Map<String, Object?>> r = await _db.query('child_profiles', columns: <String>['child_id'], where: 'child_id = ?', whereArgs: <Object?>[id]);
    return r.isEmpty ? null : id;
  }

  @override
  Future<void> setActiveChildId(String? childId) async {
    if (childId != null) {
      await _child(_db, childId);
    }
    await _db.insert('app_meta', <String, Object?>{'key': 'active_child_id', 'value': childId ?? ''}, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<int> closeOpenSessionsAsInterrupted() async {
    return _db.transaction((Transaction txn) async {
      final int t = _now();
      final List<Map<String, Object?>> open = await txn.query('sessions', columns: <String>['session_id'], where: 'ended_at IS NULL');
      final int n = await txn.rawUpdate(
        "UPDATE sessions SET ended_at = ?, outcome = 'interrupted', updated_at = ?, revision = revision + 1 WHERE ended_at IS NULL",
        <Object?>[t, t],
      );
      for (final Map<String, Object?> r in open) {
        await _sessionEndEvent(txn, r['session_id']! as String, 'interrupted', t);
      }
      return n;
    });
  }

  @override
  Future<String> startSession({required String childId, required String stepId}) async {
    return _db.transaction((Transaction txn) async {
      final ChildProfile child = await _child(txn, childId);
      final int t = _now();
      final String id = newId();
      await txn.insert('sessions', <String, Object?>{
        'session_id': id,
        'child_id': childId,
        'progress_epoch': child.progressEpoch,
        'adventure_id': FathaIds.adventure,
        'step_id': stepId,
        'engine_id': FathaIds.engineOf[stepId] ?? 'unknown',
        'started_at': t,
        'app_version': FathaIds.appVersion,
        'content_version': FathaIds.contentVersion,
        ..._stamp(t),
      });
      await _event(txn, 'session_start', t, childId: childId, sessionId: id, stepId: stepId, epoch: child.progressEpoch);
      return id;
    });
  }

  /// Inserts a learning event inside [db] (a transaction or the database).
  Future<void> _event(DatabaseExecutor db, String name, int t,
      {String? childId, String? sessionId, String? stepId, int? epoch, Map<String, Object?> payload = const <String, Object?>{}}) async {
    await db.insert('events', <String, Object?>{
      'event_id': newId(),
      'child_id': childId,
      'session_id': sessionId,
      'step_id': stepId,
      'engine_id': stepId == null ? null : FathaIds.engineOf[stepId],
      'progress_epoch': epoch,
      'name': name,
      'payload': payload.isEmpty ? null : jsonEncode(payload),
      'occurred_at': t,
      ..._stamp(t),
    });
  }

  @override
  Future<void> endSession({required String childId, required String sessionId, required SessionOutcome outcome}) async {
    await _db.transaction((Transaction txn) async {
      final int t = _now();
      final int n = await txn.rawUpdate(
        'UPDATE sessions SET ended_at = ?, outcome = ?, updated_at = ?, revision = revision + 1 WHERE session_id = ? AND child_id = ? AND ended_at IS NULL',
        <Object?>[t, outcome.name, t, sessionId, childId],
      );
      if (n == 1) {
        await _sessionEndEvent(txn, sessionId, outcome.name, t);
      }
    });
  }

  Future<void> _sessionEndEvent(DatabaseExecutor db, String sessionId, String outcome, int t) async {
    final List<Map<String, Object?>> r = await db.query('sessions', columns: <String>['child_id', 'step_id', 'progress_epoch', 'started_at'], where: 'session_id = ?', whereArgs: <Object?>[sessionId]);
    if (r.isEmpty) {
      return;
    }
    final Object? started = r.first['started_at'];
    await _event(db, 'session_end', t,
        childId: r.first['child_id'] as String?,
        sessionId: sessionId,
        stepId: r.first['step_id'] as String?,
        epoch: r.first['progress_epoch'] as int?,
        payload: <String, Object?>{'outcome': outcome, if (started is int) 'duration_ms': t - started});
  }

  @override
  Future<StepCompletion> completeStep({required String childId, required String stepId, String? sessionId, int? inGameStars}) async {
    return _db.transaction((Transaction txn) async {
      await _child(txn, childId);
      final int t = _now();
      final int updated = await txn.rawUpdate(
        '''
UPDATE step_progress SET
  last_completed_at = ?,
  times_completed = times_completed + 1,
  best_in_game_stars = CASE WHEN ? IS NULL THEN best_in_game_stars
                            WHEN best_in_game_stars IS NULL OR ? > best_in_game_stars THEN ?
                            ELSE best_in_game_stars END,
  updated_at = ?,
  revision = revision + 1
WHERE child_id = ? AND adventure_id = ? AND step_id = ?''',
        <Object?>[t, inGameStars, inGameStars, inGameStars, t, childId, FathaIds.adventure, stepId],
      );
      final bool first = updated == 0;
      if (first) {
        await txn.insert('step_progress', <String, Object?>{
          'child_id': childId,
          'adventure_id': FathaIds.adventure,
          'step_id': stepId,
          'first_completed_at': t,
          'last_completed_at': t,
          'times_completed': 1,
          'best_in_game_stars': inGameStars,
          'content_version': FathaIds.contentVersion,
          ..._stamp(t),
        });
      }
      // The one-time path reward: the unique key makes a second grant
      // impossible, whatever the caller does.
      await txn.rawInsert(
        '''
INSERT OR IGNORE INTO rewards
  (reward_id, child_id, reward_policy_id, adventure_id, step_id, reward_kind, session_id, granted_at, content_version, created_at, updated_at, revision, sync_state)
VALUES (?, ?, ?, ?, ?, 'path_star', ?, ?, ?, ?, ?, 1, 'local')''',
        <Object?>[newId(), childId, FathaIds.rewardPolicy, FathaIds.adventure, stepId, sessionId, t, FathaIds.contentVersion, t, t],
      );
      final int granted = Sqflite.firstIntValue(await txn.rawQuery('SELECT changes()')) ?? 0;
      final ChildProfile child = await _child(txn, childId);
      if (granted == 1) {
        await _event(txn, 'reward_granted', t, childId: childId, sessionId: sessionId, stepId: stepId, epoch: child.progressEpoch, payload: <String, Object?>{'reward': 'path_star', 'policy': FathaIds.rewardPolicy});
      }
      if (sessionId != null) {
        final int ended = await txn.rawUpdate(
          "UPDATE sessions SET ended_at = ?, outcome = 'completed', updated_at = ?, revision = revision + 1 WHERE session_id = ? AND child_id = ? AND ended_at IS NULL",
          <Object?>[t, t, sessionId, childId],
        );
        if (ended == 1) {
          await _sessionEndEvent(txn, sessionId, 'completed', t);
        }
      }
      // A finished step never resumes half-way.
      await txn.delete('checkpoints', where: 'child_id = ? AND adventure_id = ? AND step_id = ?', whereArgs: <Object?>[childId, FathaIds.adventure, stepId]);
      final int stars = await _stars(txn, childId);
      return StepCompletion(firstCompletion: first, rewardGranted: granted == 1, pathStars: stars);
    });
  }

  static Future<int> _stars(DatabaseExecutor db, String childId) async =>
      Sqflite.firstIntValue(await db.rawQuery(
        'SELECT count(*) FROM rewards WHERE child_id = ? AND reward_policy_id = ? AND adventure_id = ?',
        <Object?>[childId, FathaIds.rewardPolicy, FathaIds.adventure],
      )) ??
      0;

  @override
  Future<ChildProgress> progress(String childId) async {
    await _child(_db, childId);
    final List<Map<String, Object?>> rows = await _db.query(
      'step_progress',
      where: 'child_id = ? AND adventure_id = ?',
      whereArgs: <Object?>[childId, FathaIds.adventure],
    );
    final Map<String, StepRecord> steps = <String, StepRecord>{};
    for (final Map<String, Object?> r in rows) {
      final Object? id = r['step_id'], n = r['times_completed'], first = r['first_completed_at'], last = r['last_completed_at'], best = r['best_in_game_stars'];
      // Defensive: a row that cannot be read is skipped (and logged), never
      // trusted and never allowed to crash the path.
      if (id is! String || !FathaIds.steps.contains(id) || n is! int || n < 1 || first is! int || last is! int || (best != null && best is! int)) {
        debugPrint('[ProgressStore] skipping unreadable step_progress row $r');
        continue;
      }
      steps[id] = StepRecord(stepId: id, timesCompleted: n, firstCompletedAt: first, lastCompletedAt: last, bestInGameStars: best as int?);
    }
    final int stars = await _stars(_db, childId);
    return ChildProgress(steps: steps, pathStars: stars.clamp(0, FathaIds.steps.length));
  }

  @override
  Future<void> saveCheckpoint({required String childId, required String stepId, String? sessionId, required GameCheckpoint checkpoint}) async {
    final String json = jsonEncode(checkpoint.state);
    await _db.transaction((Transaction txn) async {
      await _child(txn, childId);
      final int t = _now();
      final String engine = FathaIds.engineOf[stepId] ?? 'unknown';
      final int n = await txn.rawUpdate(
        '''
UPDATE checkpoints SET state_version = ?, engine_state = ?, rounds_completed = ?, next_round = ?, session_id = ?,
  content_version = ?, updated_at = ?, revision = revision + 1
WHERE child_id = ? AND adventure_id = ? AND step_id = ? AND engine_id = ?''',
        <Object?>[checkpoint.stateVersion, json, checkpoint.roundsCompleted, checkpoint.nextRound, sessionId, FathaIds.contentVersion, t, childId, FathaIds.adventure, stepId, engine],
      );
      if (n == 0) {
        await txn.insert('checkpoints', <String, Object?>{
          'checkpoint_id': newId(),
          'child_id': childId,
          'adventure_id': FathaIds.adventure,
          'step_id': stepId,
          'engine_id': engine,
          'state_version': checkpoint.stateVersion,
          'engine_state': json,
          'rounds_completed': checkpoint.roundsCompleted,
          'next_round': checkpoint.nextRound,
          'session_id': sessionId,
          'content_version': FathaIds.contentVersion,
          ..._stamp(t),
        });
      }
      final ChildProfile child = await _child(txn, childId);
      await _event(txn, 'checkpoint_save', t, childId: childId, sessionId: sessionId, stepId: stepId, epoch: child.progressEpoch, payload: <String, Object?>{'next_round': checkpoint.nextRound, 'state_version': checkpoint.stateVersion});
    });
  }

  @override
  Future<GameCheckpoint?> loadCheckpoint({required String childId, required String stepId}) async {
    await _child(_db, childId);
    final List<Map<String, Object?>> rows = await _db.query(
      'checkpoints',
      where: 'child_id = ? AND adventure_id = ? AND step_id = ?',
      whereArgs: <Object?>[childId, FathaIds.adventure, stepId],
    );
    if (rows.isEmpty) {
      return null;
    }
    final Map<String, Object?> r = rows.first;
    final Object? v = r['state_version'], next = r['next_round'], done = r['rounds_completed'], raw = r['engine_state'];
    Object? state;
    try {
      state = raw is String ? jsonDecode(raw) : null;
    } catch (_) {
      state = null;
    }
    if (v is! int || v < 1 || next is! int || next < 0 || done is! int || done < 0 || state is! Map<String, Object?>) {
      debugPrint('[ProgressStore] discarding unreadable checkpoint for $stepId: $r');
      await clearCheckpoint(childId: childId, stepId: stepId);
      return null;
    }
    return GameCheckpoint(stateVersion: v, nextRound: next, roundsCompleted: done, state: state);
  }

  @override
  Future<void> clearCheckpoint({required String childId, required String stepId}) async {
    await _db.delete('checkpoints', where: 'child_id = ? AND adventure_id = ? AND step_id = ?', whereArgs: <Object?>[childId, FathaIds.adventure, stepId]);
  }

  @override
  Future<int> priorAttempts({required String childId, required String promptId}) async {
    final ChildProfile c = await _child(_db, childId);
    return Sqflite.firstIntValue(await _db.rawQuery(
          'SELECT count(*) FROM attempts WHERE child_id = ? AND progress_epoch = ? AND prompt_id = ?',
          <Object?>[childId, c.progressEpoch, promptId],
        )) ??
        0;
  }

  @override
  Future<bool> recordAttempt(AttemptRecord a) async {
    if (a.promptId.isEmpty || a.attemptSeq < 1 || a.hintCount < 0 || a.durationMs < 0 || (a.phase != 'training' && a.phase != 'independent')) {
      throw InvalidRecordException('attempt ${a.attemptId}');
    }
    return _db.transaction((Transaction txn) async {
      final ChildProfile c = await _child(txn, a.childId);
      await txn.rawInsert(
        '''
INSERT OR IGNORE INTO attempts
  (attempt_id, child_id, session_id, progress_epoch, adventure_id, step_id, activity_id, engine_id, prompt_id, item_id, attempt_seq, phase,
   first_choice, is_first_attempt, correct, hint_count, duration_ms, occurred_at, content_version, created_at, updated_at, revision, sync_state)
VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1, 'local')''',
        <Object?>[
          a.attemptId, a.childId, a.sessionId, c.progressEpoch, FathaIds.adventure, a.stepId, a.activityId, a.engineId, a.promptId, a.itemId, //
          a.attemptSeq, a.phase, a.choice, a.isFirstAttempt ? 1 : 0, a.correct ? 1 : 0, a.hintCount, a.durationMs, a.occurredAt,
          FathaIds.contentVersion, a.occurredAt, a.occurredAt,
        ],
      );
      return (Sqflite.firstIntValue(await txn.rawQuery('SELECT changes()')) ?? 0) == 1;
    });
  }

  @override
  Future<void> recordEvent(LearningEvent e) async {
    int? epoch;
    if (e.childId != null) {
      epoch = (await _child(_db, e.childId!)).progressEpoch;
    }
    await _db.insert('events', <String, Object?>{
      'event_id': e.eventId,
      'child_id': e.childId,
      'session_id': e.sessionId,
      'step_id': e.stepId,
      'engine_id': e.engineId,
      'progress_epoch': epoch,
      'name': e.name,
      'payload': e.payload.isEmpty ? null : jsonEncode(e.payload),
      'occurred_at': e.occurredAt,
      ..._stamp(e.occurredAt),
    });
  }

  @override
  Future<List<AttemptRecord>> attempts(String childId) async {
    final List<Map<String, Object?>> rows = await _db.query('attempts', where: 'child_id = ?', whereArgs: <Object?>[childId], orderBy: 'occurred_at, attempt_seq');
    return <AttemptRecord>[
      for (final Map<String, Object?> r in rows)
        AttemptRecord(
          attemptId: r['attempt_id']! as String,
          childId: r['child_id']! as String,
          sessionId: r['session_id']! as String,
          stepId: r['step_id']! as String,
          engineId: r['engine_id']! as String,
          promptId: r['prompt_id']! as String,
          itemId: r['item_id'] as String?,
          attemptSeq: r['attempt_seq']! as int,
          phase: r['phase']! as String,
          choice: (r['first_choice'] as String?) ?? '',
          correct: r['correct'] == 1,
          isFirstAttempt: r['is_first_attempt'] == 1,
          hintCount: r['hint_count']! as int,
          durationMs: (r['duration_ms'] as int?) ?? 0,
          occurredAt: r['occurred_at']! as int,
          progressEpoch: r['progress_epoch']! as int,
        ),
    ];
  }

  @override
  Future<List<LearningEvent>> events(String childId) async {
    final List<Map<String, Object?>> rows = await _db.query('events', where: 'child_id = ?', whereArgs: <Object?>[childId], orderBy: 'occurred_at, rowid');
    return <LearningEvent>[
      for (final Map<String, Object?> r in rows)
        LearningEvent(
          eventId: r['event_id']! as String,
          name: r['name']! as String,
          occurredAt: r['occurred_at']! as int,
          childId: r['child_id'] as String?,
          sessionId: r['session_id'] as String?,
          stepId: r['step_id'] as String?,
          engineId: r['engine_id'] as String?,
          payload: r['payload'] is String ? (jsonDecode(r['payload']! as String) as Map<String, Object?>) : const <String, Object?>{},
        ),
    ];
  }

  @override
  Future<bool> recordReadingEvidence(ReadingEvidence e) async {
    if (!ReadingEvidence.kinds.contains(e.probeKind) || e.observerScore < 0 || e.observerScore > 2 || e.itemId.isEmpty || e.probeId.isEmpty || e.probeRound < 1) {
      throw InvalidRecordException('evidence ${e.evidenceId}');
    }
    return _db.transaction((Transaction txn) async {
      final ChildProfile c = await _child(txn, e.childId);
      await txn.rawInsert(
        '''
INSERT OR IGNORE INTO reading_evidence
  (evidence_id, child_id, session_id, progress_epoch, probe_id, probe_kind, item_id, probe_round, unseen_verified, observer_score,
   assistance, duration_ms, note, recorded_at, content_version, created_at, updated_at, revision, sync_state)
VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1, 'local')''',
        <Object?>[
          e.evidenceId, e.childId, e.sessionId, c.progressEpoch, e.probeId, e.probeKind, e.itemId, e.probeRound, e.unseenVerified ? 1 : 0, //
          e.observerScore, e.assistance, e.durationMs, e.note, e.recordedAt, FathaIds.contentVersion, e.recordedAt, e.recordedAt,
        ],
      );
      final bool added = (Sqflite.firstIntValue(await txn.rawQuery('SELECT changes()')) ?? 0) == 1;
      if (added) {
        await _event(txn, 'observer_score', e.recordedAt, childId: e.childId, sessionId: e.sessionId, epoch: c.progressEpoch, payload: <String, Object?>{'probe': e.probeId, 'item': e.itemId, 'score': e.observerScore});
      }
      return added;
    });
  }

  @override
  Future<List<ReadingEvidence>> readingEvidence(String childId) async {
    final List<Map<String, Object?>> rows = await _db.query('reading_evidence', where: 'child_id = ?', whereArgs: <Object?>[childId], orderBy: 'recorded_at');
    return <ReadingEvidence>[
      for (final Map<String, Object?> r in rows)
        ReadingEvidence(
          evidenceId: r['evidence_id']! as String,
          childId: r['child_id']! as String,
          sessionId: r['session_id'] as String?,
          probeId: r['probe_id']! as String,
          probeKind: r['probe_kind']! as String,
          itemId: r['item_id']! as String,
          probeRound: r['probe_round']! as int,
          unseenVerified: r['unseen_verified'] == 1,
          observerScore: r['observer_score']! as int,
          assistance: r['assistance'] as String?,
          durationMs: r['duration_ms'] as int?,
          note: r['note'] as String?,
          recordedAt: r['recorded_at']! as int,
          progressEpoch: r['progress_epoch']! as int,
        ),
    ];
  }

  @override
  Future<void> saveMastery(String childId, List<MasteryRecord> records) async {
    await _db.transaction((Transaction txn) async {
      final ChildProfile c = await _child(txn, childId);
      final int t = _now();
      await txn.delete('mastery', where: 'child_id = ?', whereArgs: <Object?>[childId]);
      for (final MasteryRecord m in records) {
        await txn.insert('mastery', <String, Object?>{
          'child_id': childId,
          'skill_id': m.skillId,
          'progress_epoch': c.progressEpoch,
          'estimated_level': m.estimatedLevel,
          'evidence_count': m.evidenceCount,
          'last_reviewed': m.lastReviewed,
          'next_review_at': m.nextReviewAt,
          'created_at': t,
          'updated_at': t,
        });
      }
    });
  }

  @override
  Future<List<MasteryRecord>> mastery(String childId) async {
    final List<Map<String, Object?>> rows = await _db.query('mastery', where: 'child_id = ?', whereArgs: <Object?>[childId], orderBy: 'skill_id');
    return <MasteryRecord>[
      for (final Map<String, Object?> r in rows)
        MasteryRecord(
          skillId: r['skill_id']! as String,
          estimatedLevel: r['estimated_level'] as int?,
          evidenceCount: r['evidence_count']! as int,
          lastReviewed: r['last_reviewed'] as int?,
          nextReviewAt: r['next_review_at'] as int?,
        ),
    ];
  }

  @override
  Future<void> resetLearningProgress(String childId, {required bool retainEvidence}) async {
    await _db.transaction((Transaction txn) async {
      await _child(txn, childId);
      // Mastery is derived; it is cleared and recomputed by the repository.
      final List<String> tables = retainEvidence ? <String>['mastery', 'rewards', 'checkpoints', 'step_progress'] : kChildTables;
      for (final String table in tables) {
        await txn.delete(table, where: 'child_id = ?', whereArgs: <Object?>[childId]);
      }
      final int t = _now();
      await txn.rawUpdate(
        'UPDATE child_profiles SET progress_epoch = progress_epoch + 1, updated_at = ?, revision = revision + 1 WHERE child_id = ?',
        <Object?>[t, childId],
      );
    });
  }

  @override
  Future<void> deleteChild(String childId) async {
    await _db.transaction((Transaction txn) async {
      await _child(txn, childId);
      // Explicit deletes (then the profile; cascades cover anything else).
      for (final String table in kChildTables) {
        await txn.delete(table, where: 'child_id = ?', whereArgs: <Object?>[childId]);
      }
      await txn.delete('child_profiles', where: 'child_id = ?', whereArgs: <Object?>[childId]);
      final String? active = await _meta(txn, 'active_child_id');
      if (active == childId) {
        await txn.insert('app_meta', <String, Object?>{'key': 'active_child_id', 'value': ''}, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  @override
  Future<ChildDataCounts> counts(String childId) async {
    final Map<String, int> out = <String, int>{};
    for (final String table in <String>['child_profiles', ...kChildTables]) {
      out[table] = Sqflite.firstIntValue(await _db.rawQuery('SELECT count(*) FROM $table WHERE child_id = ?', <Object?>[childId])) ?? 0;
    }
    return ChildDataCounts(out);
  }

  @override
  Future<void> close() => _db.close();
}
