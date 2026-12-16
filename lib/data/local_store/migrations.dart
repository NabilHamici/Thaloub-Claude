/// Schema migrations for the local progress database.
///
/// `kMigrations[i]` upgrades the schema from version `i` to `i + 1`; the
/// database's `PRAGMA user_version` is the number of migrations applied.
/// Migrations only ever add to the schema (no destructive changes).
///
/// SQL here avoids features newer than SQLite 3.9 (no UPSERT, no JSON
/// functions) because Android minSdk 24 ships SQLite 3.9.
library;

/// One migration: statements run in order inside the open transaction.
typedef Migration = List<String>;

const String _sync = '''
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  revision INTEGER NOT NULL DEFAULT 1 CHECK (revision >= 1),
  sync_state TEXT NOT NULL DEFAULT 'local' CHECK (sync_state IN ('local', 'pending', 'synced'))''';

/// v1 — profiles, step progress, one-time rewards, sessions, checkpoints,
/// and the reserved attempt / reading-evidence / event tables (PDF §9.3).
const Migration migrationV1 = <String>[
  '''
CREATE TABLE app_meta (
  key TEXT PRIMARY KEY NOT NULL,
  value TEXT NOT NULL
)''',
  '''
CREATE TABLE child_profiles (
  child_id TEXT PRIMARY KEY NOT NULL,
  avatar_key TEXT NOT NULL,
  nickname TEXT CHECK (nickname IS NULL OR length(nickname) BETWEEN 1 AND 24),
  progress_epoch INTEGER NOT NULL DEFAULT 1 CHECK (progress_epoch >= 1),
$_sync
)''',
  '''
CREATE TABLE sessions (
  session_id TEXT PRIMARY KEY NOT NULL,
  child_id TEXT NOT NULL REFERENCES child_profiles (child_id) ON DELETE CASCADE,
  progress_epoch INTEGER NOT NULL,
  adventure_id TEXT NOT NULL,
  step_id TEXT NOT NULL,
  engine_id TEXT NOT NULL,
  started_at INTEGER NOT NULL,
  ended_at INTEGER,
  outcome TEXT CHECK (outcome IN ('completed', 'abandoned', 'interrupted')),
  app_version TEXT NOT NULL,
  content_version TEXT NOT NULL,
$_sync,
  UNIQUE (session_id, child_id),
  CHECK ((ended_at IS NULL AND outcome IS NULL) OR (ended_at IS NOT NULL AND outcome IS NOT NULL))
)''',
  'CREATE INDEX sessions_by_child ON sessions (child_id, ended_at)',
  '''
CREATE TABLE step_progress (
  child_id TEXT NOT NULL REFERENCES child_profiles (child_id) ON DELETE CASCADE,
  adventure_id TEXT NOT NULL,
  step_id TEXT NOT NULL,
  first_completed_at INTEGER NOT NULL,
  last_completed_at INTEGER NOT NULL,
  times_completed INTEGER NOT NULL CHECK (times_completed >= 1),
  best_in_game_stars INTEGER CHECK (best_in_game_stars IS NULL OR best_in_game_stars BETWEEN 0 AND 5),
  content_version TEXT NOT NULL,
$_sync,
  PRIMARY KEY (child_id, adventure_id, step_id)
)''',
  '''
CREATE TABLE rewards (
  reward_id TEXT PRIMARY KEY NOT NULL,
  child_id TEXT NOT NULL REFERENCES child_profiles (child_id) ON DELETE CASCADE,
  reward_policy_id TEXT NOT NULL,
  adventure_id TEXT NOT NULL,
  step_id TEXT NOT NULL,
  reward_kind TEXT NOT NULL CHECK (reward_kind IN ('path_star')),
  session_id TEXT,
  granted_at INTEGER NOT NULL,
  content_version TEXT NOT NULL,
$_sync,
  UNIQUE (child_id, reward_policy_id, adventure_id, step_id),
  FOREIGN KEY (session_id, child_id) REFERENCES sessions (session_id, child_id)
)''',
  '''
CREATE TABLE checkpoints (
  checkpoint_id TEXT PRIMARY KEY NOT NULL,
  child_id TEXT NOT NULL REFERENCES child_profiles (child_id) ON DELETE CASCADE,
  adventure_id TEXT NOT NULL,
  step_id TEXT NOT NULL,
  engine_id TEXT NOT NULL,
  state_version INTEGER NOT NULL CHECK (state_version >= 1),
  engine_state TEXT NOT NULL,
  rounds_completed INTEGER NOT NULL DEFAULT 0 CHECK (rounds_completed >= 0),
  next_round INTEGER NOT NULL DEFAULT 0 CHECK (next_round >= 0),
  session_id TEXT,
  content_version TEXT NOT NULL,
$_sync,
  UNIQUE (child_id, adventure_id, step_id, engine_id),
  FOREIGN KEY (session_id, child_id) REFERENCES sessions (session_id, child_id)
)''',
  '''
CREATE TABLE attempts (
  attempt_id TEXT PRIMARY KEY NOT NULL,
  child_id TEXT NOT NULL REFERENCES child_profiles (child_id) ON DELETE CASCADE,
  session_id TEXT NOT NULL,
  progress_epoch INTEGER NOT NULL,
  adventure_id TEXT NOT NULL,
  step_id TEXT NOT NULL,
  activity_id TEXT NOT NULL,
  engine_id TEXT NOT NULL,
  prompt_id TEXT NOT NULL,
  item_id TEXT,
  attempt_seq INTEGER NOT NULL CHECK (attempt_seq >= 1),
  phase TEXT NOT NULL CHECK (phase IN ('training', 'independent')),
  first_choice TEXT,
  is_first_attempt INTEGER NOT NULL CHECK (is_first_attempt IN (0, 1)),
  correct INTEGER NOT NULL CHECK (correct IN (0, 1)),
  hint_count INTEGER NOT NULL DEFAULT 0 CHECK (hint_count >= 0),
  duration_ms INTEGER CHECK (duration_ms IS NULL OR duration_ms >= 0),
  occurred_at INTEGER NOT NULL,
  content_version TEXT NOT NULL,
$_sync,
  UNIQUE (session_id, prompt_id, attempt_seq),
  FOREIGN KEY (session_id, child_id) REFERENCES sessions (session_id, child_id) ON DELETE CASCADE
)''',
  'CREATE INDEX attempts_by_child ON attempts (child_id)',
  '''
CREATE TABLE reading_evidence (
  evidence_id TEXT PRIMARY KEY NOT NULL,
  child_id TEXT NOT NULL REFERENCES child_profiles (child_id) ON DELETE CASCADE,
  session_id TEXT,
  progress_epoch INTEGER NOT NULL,
  probe_id TEXT NOT NULL,
  probe_kind TEXT NOT NULL CHECK (probe_kind IN ('baseline_cold_read', 'cold_read', 'transfer', 'retention_48h')),
  item_id TEXT NOT NULL,
  probe_round INTEGER NOT NULL DEFAULT 1 CHECK (probe_round >= 1),
  unseen_verified INTEGER NOT NULL CHECK (unseen_verified IN (0, 1)),
  observer_score INTEGER NOT NULL CHECK (observer_score IN (0, 1, 2)),
  assistance TEXT,
  duration_ms INTEGER CHECK (duration_ms IS NULL OR duration_ms >= 0),
  note TEXT,
  recorded_at INTEGER NOT NULL,
  content_version TEXT NOT NULL,
$_sync,
  UNIQUE (child_id, probe_id, item_id, probe_round),
  FOREIGN KEY (session_id, child_id) REFERENCES sessions (session_id, child_id)
)''',
  'CREATE INDEX evidence_by_child ON reading_evidence (child_id)',
  '''
CREATE TABLE events (
  event_id TEXT PRIMARY KEY NOT NULL,
  child_id TEXT REFERENCES child_profiles (child_id) ON DELETE CASCADE,
  session_id TEXT,
  name TEXT NOT NULL,
  payload TEXT,
  occurred_at INTEGER NOT NULL,
$_sync,
  FOREIGN KEY (session_id, child_id) REFERENCES sessions (session_id, child_id)
)''',
  'CREATE INDEX events_by_child ON events (child_id)',
];

/// v2 (Stage 3) — additive only: learning events carry their step, engine
/// and the child's progress epoch; indexes for per-prompt attempt counts and
/// per-session events. No existing row or column changes.
const Migration migrationV2 = <String>[
  'ALTER TABLE events ADD COLUMN step_id TEXT',
  'ALTER TABLE events ADD COLUMN engine_id TEXT',
  'ALTER TABLE events ADD COLUMN progress_epoch INTEGER',
  'CREATE INDEX attempts_by_prompt ON attempts (child_id, progress_epoch, prompt_id)',
  'CREATE INDEX events_by_session ON events (session_id)',
];

/// v3 (Stage 6) — additive only: the PDF's Mastery entity (p26: skillId,
/// estimatedLevel, evidenceCount, lastReviewed, nextReviewAt), one row per
/// child and skill. Derived from observer reading evidence only (p24: not
/// from game success); recomputed whenever evidence or step 9 changes.
const Migration migrationV3 = <String>[
  '''
CREATE TABLE mastery (
  child_id TEXT NOT NULL REFERENCES child_profiles (child_id) ON DELETE CASCADE,
  skill_id TEXT NOT NULL,
  progress_epoch INTEGER NOT NULL,
  estimated_level INTEGER CHECK (estimated_level IS NULL OR estimated_level IN (0, 1, 2)),
  evidence_count INTEGER NOT NULL DEFAULT 0 CHECK (evidence_count >= 0),
  last_reviewed INTEGER,
  next_review_at INTEGER,
$_sync,
  PRIMARY KEY (child_id, skill_id)
)''',
];

/// Every migration, in order. The schema version is `kMigrations.length`.
const List<Migration> kMigrations = <Migration>[migrationV1, migrationV2, migrationV3];

/// Child-owned tables, in a safe delete order (children of `sessions`
/// first).
const List<String> kChildTables = <String>[
  'mastery',
  'events',
  'reading_evidence',
  'attempts',
  'rewards',
  'checkpoints',
  'step_progress',
  'sessions',
];
