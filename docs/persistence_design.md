# Local persistence — design (MVP Stage 1)

PDF references: §8.5 p24 (local store with schema and migrations), §9.3
p25–26 (entities), SAVE-01 / REWARD-01 / EVENT-01 / OBS-01 p29.

## Storage
- SQLite (`sqflite` 2.4.7) in the app support folder:
  `<ApplicationSupport>/osratouna_progress.db` — survives app updates while
  the bundle id stays the same (iOS `com.osratouna.fatha.osratounaFatha`,
  Android `com.osratouna.fatha.osratouna_fatha`).
- `PRAGMA user_version` = number of migrations applied
  (`lib/data/local_store/migrations.dart`). Migrations only add.
- Foreign keys on. No SQL newer than SQLite 3.9 (Android minSdk 24): no
  UPSERT, no JSON functions; JSON is validated in Dart.
- Developer launch flags (`TRAIL=1`, `JOIN=1`, …) and widget tests use an
  isolated in-memory store (`MemoryProgressStore`) and never open the file.

## Schema v1
Conventions: ids are device-generated UUID v4 text; times are UTC ms;
child-owned tables carry `child_id` (FK → `child_profiles`, ON DELETE
CASCADE), `content_version`, `created_at`, `updated_at`, `revision`,
`sync_state` (`local` | `pending` | `synced`; sync itself is not built).
Session references use the composite key `(session_id, child_id)`, so a
record can never point at another child's session.

| Table | Key / constraints | Notes |
|---|---|---|
| `app_meta` | PK `key` | `device_install_id`, `active_child_id`, `last_recovery` |
| `child_profiles` | PK `child_id`; nickname ≤ 24 chars | `avatar_key`, optional `nickname` (local only), `progress_epoch` |
| `sessions` | PK `session_id`; UNIQUE(`session_id`,`child_id`); outcome ∈ completed/abandoned/interrupted; `ended_at` ⇔ `outcome` | `progress_epoch`, `engine_id`, `app_version` |
| `step_progress` | PK(`child_id`,`adventure_id`,`step_id`); `times_completed` ≥ 1; `best_in_game_stars` 0–5 or null | stable step ids: `ra_clip`, `ra_run`, `sa_clip`, `sa_balloons`, `ma_intro`, `ma_factory`, `paint`, `join`, `trail` |
| `rewards` | PK `reward_id`; UNIQUE(`child_id`,`reward_policy_id`,`adventure_id`,`step_id`); kind = `path_star` | policy `reward_v1` ⇒ ≤ 9 path stars |
| `checkpoints` | PK `checkpoint_id`; UNIQUE(`child_id`,`adventure_id`,`step_id`,`engine_id`); `state_version` ≥ 1 | Stage 2 |
| `attempts` (reserved) | PK `attempt_id` (= clientEventId); UNIQUE(`session_id`,`prompt_id`,`attempt_seq`); phase ∈ training/independent; FK session ON DELETE CASCADE | Stage 3 |
| `reading_evidence` (reserved) | PK `evidence_id`; UNIQUE(`child_id`,`probe_id`,`item_id`,`probe_round`); probe_kind ∈ baseline_cold_read/cold_read/transfer/retention_48h; observer_score ∈ 0/1/2 | Stages 3–4 |
| `events` (reserved) | PK `event_id` | PDF §11.1 events, Stage 3 |

## Rules
- **Current step** = the first step not yet completed (`ChildProgress.prefixDone`); replays never move it back.
- **Path reward**: granted in the same transaction as the step record with `INSERT OR IGNORE` on the unique key — at most once per child, policy and step. Best in-game stars are kept separately in `step_progress`.
- **Sessions**: opened when a step is launched; `completed` with the step, `abandoned` via the home button; any session still open at the next launch is closed as `interrupted` (app killed). Interrupted steps stay current; no reward.
- **Launch**: no profiles → create the first; one → reopen it; several → "مَن يلعب الآن؟" picker. Switching child afterwards is behind the adult gate (long press on Home's gear, then a sum).
- **Reset learning progress** (adult): deletes the child's `step_progress`, `rewards`, `checkpoints` and raises `progress_epoch`. By default also deletes `sessions`, `attempts`, `reading_evidence`, `events`. Keeping those requires a second, explicit confirmation that states what is kept and why; kept rows keep their old epoch.
- **Delete child** (adult): deletes the profile and every child-owned row in one transaction; nothing (no tombstone, no evidence) is kept.
- **Recovery**: an unreadable file, a failed `PRAGMA quick_check` or a newer schema → the file (and journals) is renamed `*.corrupt-<time>` (never deleted), a fresh database is created and `last_recovery` is recorded. Unreadable rows are skipped and logged.
- **QA lock**: `unlockAllCards` is `--dart-define=QA_UNLOCK_ALL=1` and never in release builds (`QaConfig`).

## Tests
- `test/unit/progress_store_test.dart` — contract (SQLite and memory), migrations, recovery, constraints, cross-child FK, reset, delete, QA lock.
- `test/widget/progress_persistence_test.dart` — the path/Home/profiles UI over the store.
- `integration_test/progress_restart_1_test.dart` + `_2_test.dart` — real app process restart on the iOS simulator.

## Stage 2 — round-level checkpoints (SAVE-01)

PDF: p6 (a session force-closed at any point returns to the correct
checkpoint), p11 (G02 loop "… → checkpoint → finish"; acceptance "resume from
checkpoint"), p15 (force-close resume in the FTH-01 acceptance), p23 (§8.1–8.2:
Checkpoint independent so resume is exact; engine `snapshot()` / `restore()`),
p26 (§9.3 Checkpoint: adventureId, activityId, engineState, stateVersion,
rewardGranted), p29 (SAVE-01: force close in every engine returns the correct
checkpoint), p34 (every engine supports Resume).

Mapping to the PDF entity: `activityId` = our `step_id` (+ `engine_id`);
`engineState` = `engine_state` (JSON); `stateVersion` = `state_version`;
`rewardGranted` is kept in `rewards` (unique per child/policy/step) rather
than on the checkpoint, so it cannot drift.

### Flow
1. The path opens a session, loads the child's checkpoint for the step, and
   asks the step's game whether it accepts it (`<Game>.acceptsCheckpoint`).
   A refused checkpoint (unknown version, wrong type, inconsistent values) is
   deleted and the game starts from its beginning — never a half-restore.
2. The game is given `resume:` and `onCheckpoint:`; every checkpoint it emits
   is saved through `ProgressRepository.saveCheckpoint` (one row per child,
   adventure, step and engine, replaced each time).
3. Completing the step deletes its checkpoint in the same transaction as the
   step record and the one-time reward.
4. Intros (steps 1, 3, 5) have no checkpoints: an interrupted intro is
   recorded as `interrupted` and restarts from the beginning.

A checkpoint exists only once the first round has started; a kill during a
game's opening story restarts that story (the same rule as the intros).

### Per game (state_version 1)
| Step | Saved when | State | Restored |
|---|---|---|---|
| 9 Sound trail | each round start; a removed card / wrong pick; after the last reading (5) | stars, readings, wrong/hint/replay totals; in the find round: card order, removed cards, wrongs | monuments awake, twilight lifted, Thaloub at the word or the circle, the round (with the same cards), or the canvas painting + finale |
| 8 Letter bridge | each round start; after each link (held / snapped); the word stage (5) | stars, built bridge segments (letter groups), join/snap/wrong/hint/replay totals; in a round: held links, closed-off links, wrongs | old bridge already fallen, pen in hand, bridge segments, the round with held links fused and closed-off links, or the رَسَمَ word stage → last flight → crossing |
| 7 Magic painting | each round start (with the bubble arrangement); each wrong tap; a region finished painting (next round, before the stage interlude); finale (6) | stars, flips, totals, last answer slot; in a round: bubble order, wrongs | board in place with outline, brush in hand, pot awake, regions painted, the round with the same bubbles (and the simplification after two wrongs), or the finale |
| 4 سَ balloons | each round start; each catch; round complete (say it); the flight to the next roof; finale (2) | stage (play/say), found, pops, hints | landed on the right roof (camera), caught targets in the pill (no covers for them), the round / the "say it" pause / the finale |
| 6 مَ factory | first instruction; each catch; a hall finished (next hall / say it); finale (2) | stage (play/say), found, cart position, wrong catches, misses, hints | the right hall, the cart where it stood with its cargo, the hall's instruction then play / the "say it" pause / the finale |
| 2 Thaloub Run | each catch of رَ (PDF G02 checkpoint) | distance `u`, caught, misses, coins | same level from the saved place, caught letters in their slots, passed objects gone, nothing on top of Thaloub, enough رَ ahead; the short countdown again; after the third catch, straight to the finish gate |

Limits (by design): a gesture in progress at the moment of the kill (a
finger mid-slide, a stone mid-drag, a jump in the air) is not saved; the
round resumes at its last saved state. Restores skip the story lines that
were already heard (opening story, the stage interludes in steps 7 and 4/6's
flight/gate) and continue with the round's own prompt.

### Tests
- Unit, per game: `test/unit/{trail,join,paint,sa_balloon,ma_factory,thaloob_run}_checkpoint_test.dart` — checkpoints emitted while playing; restore at every saved point equals a played game and plays on to the end; mid-round state; invalid / outdated / inconsistent checkpoints refused.
- Store: `test/unit/progress_store_test.dart` — save/replace per child and step, cleared on completion and reset, unreadable JSON discarded.
- Path: `test/widget/step_resume_test.dart` — each game receives and restores its checkpoint through the path, refuses invalid ones (discarded), kill → relaunch → resume → finish with one star and the other child untouched; intros interrupted and restarted.
- Device (iOS simulator, two app processes per game): `integration_test/step{9,8,7,4,6,2}_resume_{1,2}_test.dart` (logs in `docs/stage2_evidence/`).

## Stage 3 — attempts, events, reading evidence (EVENT-01)

PDF: p6 (first attempt, hints, duration saved locally; a double tap is not
two attempts), p10–13 (engine events), p25 (§9.3 Attempt and
ReadingEvidence), p28 (§11.1 events, §11.4 what is not reading).

Schema v2 adds `events.step_id`, `events.engine_id`, `events.progress_epoch`,
and indexes `attempts_by_prompt` and `events_by_session`. No column is
rewritten. A v1 file migrates in place.

`SessionRecorder` is the only writer games use. It queues writes, stamps a
UUID and UTC time, counts a first attempt across sessions in the current
progress epoch, and drops the same choice within 300 ms. Every gameplay
attempt is `phase = training`. The recorder has no method that inserts
`reading_evidence`. That table is filled by the adult cold-read
(`finishColdRead`, Stage 4), never by a game.

The path opens the session, then `recorderFor`, then passes that object as
`events:` into steps 2, 4, 6, 7, 8 and 9. Steps 1, 3 and 5 are not given it.

## Stage 4 — adult cold read before step 1

No schema change. The same `reading_evidence` table stores one baseline row
per child for probe `FTH-01-baseline`, item «رَسَمَ», kind
`baseline_cold_read`. The session step id is `observer_cold_read`. It is not
in `FathaIds.steps`, so it is not a path card and it does not grant a star.

`beginColdRead` writes `observer_open` and returns null once step 1 is
complete. `finishColdRead` writes the score (0, 1, or 2), duration, and an
optional note, then closes the session as `completed`. Leaving without a
score closes it as `abandoned` or, if the app is killed, `interrupted` on
the next launch. A score of 2 does not store assistance. Gameplay still
cannot insert evidence.

Mapping: `docs/stage4_observer_and_cold_read.md`.


