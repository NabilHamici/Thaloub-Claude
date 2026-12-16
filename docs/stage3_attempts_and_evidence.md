# Stage 3 — attempt log, learning events and reading evidence

Source: `docs/Osratouna_Fatha_Bible_v2.pdf` (re-read 2026-12-13).

## 1. PDF requirements

| ID | Requirement | PDF |
|---|---|---|
| S3-1 | Progress is not completion only: first attempt and hints matter (and 48 h retention) | p3 §1.4 |
| S3-2 | Tapping the right letter or building the word is **not** evidence that the child read it | p3 §1.2 |
| S3-3 | No ASR; a human observer records reading evidence | p3, p5, p13, p14 |
| S3-4 | Attempt log is a must-build item | p5 §2.1 |
| S3-5 | Every first attempt / hint / duration is saved locally | p6 DoD |
| S3-6 | No audio overlap; a double tap never creates a double Attempt | p6 DoD, p29 TAP-01 |
| S3-7 | Hint after two practice errors or 4–6 s idle; never in a cold probe | p8 §3.3 |
| S3-8 | G01 events: game_start, prompt_played, first_attempt, target_hit, distractor_hit, hint_shown, round_complete, game_complete; first attempt saved before any hint | p10 |
| S3-9 | G02 events: run_start, target_spawn, jump, collect_correct, collect_wrong, obstacle_hit, checkpoint, run_finish | p11 |
| S3-10 | G05 events: wasl_start, tile_pick, tile_drop, snap_correct, snap_wrong, reshape, word_complete, hint_shown | p13 |
| S3-11 | G06 events: blend_start, unit_enter, unit_audio, blend_complete, independent_prompt, observer_open; tracing success is not reading evidence | p13 |
| S3-12 | `firstAttemptCorrect` recorded before any hint (Game 1) | p14 |
| S3-13 | The attempt log distinguishes training from independent evidence | p15 |
| S3-14 | Attempt has a stable `clientEventId` / `attemptId` (future sync) | p24 §8.5 |
| S3-15 | Attempt fields: attemptId, childId, activityId, promptId, firstChoice, correct, hintCount, durationMs, timestamp | p25 §9.3 |
| S3-16 | ReadingEvidence fields: itemId, childId, unseenVerified, observerScore, assistance, durationMs, timestamp | p25 §9.3 |
| S3-17 | Minimal events: session_start, adventure_open, engine_start, prompt_played, first_attempt, attempt_correct, attempt_wrong, hint_shown, checkpoint_save, observer_open, observer_score, reward_granted, session_end | p28 §11.1 |
| S3-18 | Observer score 0/1/2 (Independent / Assisted-Partial / Incorrect-No read); assistance recorded | p14, p28 §11.2 |
| S3-19 | Not "reading": pop the right letter, catch it in the runner, build by drag after a model, guided sound-trail tracing, repeating after hearing | p28 §11.4 |
| S3-20 | Measures: time-to-first-action, completion, hints, exits, voluntary replay, where children leave | p30 §13 |
| S3-21 | Mastery is separate from attempts (later) | p23, p24 |

Out of Stage 3 (later stages, listed so nothing is dropped): the observer
gate and scoring UI, cold read and transfer probes (Stage 4: S3-3 UI, S3-18
UI, observer_open/observer_score events); mastery and 48 h retention review
(S3-1 retention, S3-21 — a later stage); hint timing 4–6 s (S3-7 — current
games use 7–8 s, a content/UX change to agree).

## 2. Definitions

- **Prompt** — one thing the child is asked to do, with a stable id
  (`<step>.<round/item>`). It opens when the game first accepts an answer to
  it (`prompt_played`).
- **Attempt** — one answer the game accepts and judges: a choice that is
  either right (`correct = 1`) or not (`correct = 0`). Input the game ignores
  (locked, between rounds, a tap on nothing) is not an attempt.
- **First attempt** — the first attempt *this child* makes on that prompt in
  the current progress epoch, across sessions (a prompt re-asked after an
  interruption or a replay is not "first" again; after a reset it is).
- **Retry** — any later attempt on the same prompt (`attempt_seq > 1`).
- **Hint** — any help the game gives toward the answer: the idle hint, a
  demonstration after an error (Step 9 "from the right" / "finish"), the
  simplification after repeated errors. `hint_count` on an attempt = hints
  shown for that prompt before it.
- **Success / failure** — the attempt's `correct` value.
- **Duration** — milliseconds from the prompt opening to the attempt.
- **Completion** — the step's session ends `completed` (and `reward_granted`
  when the one-time star is new); `abandoned` (home button) and
  `interrupted` (app killed) are exits.
- **Phase** — every in-game attempt is `training` (S3-2, S3-13, S3-19).
  `independent` is reserved for Stage 4 probes; reading evidence is recorded
  only through the observer API, never from game attempts.

### Per game
| Step | Prompt | Attempt (choice) | Correct when | Hints counted |
|---|---|---|---|---|
| 2 Thaloub Run | `ra_run.catch<k>` (the k-th رَ) | each رَ reached: caught (`ra`) or passed (`missed`) | caught | the tap hint |
| 4 سَ balloons | `sa_balloons.r<r>.t<i>` | catching a target (`target`); balloon pops are search, recorded as events | always (no distractor letters — see gaps) | idle hint |
| 6 مَ factory | `ma_factory.s<s>.c<k>` | an item landing in the cart (its kind) | the hall's target | idle hint |
| 7 Painting | `paint.r<r>` | a bubble tap (letter) | the asked letter | idle hint, simplification |
| 8 Bridge | `join.r<r>.l<k>` | a link drawn (`holds` / `snap`) | holds; in the رَ discovery round the try itself | idle hint, simplification |
| 9 Trail | `trail.r<r>` | a slide (`read`, `wrong_way`, `incomplete`, `slow`) or a card (word key) | a full right-to-left reading (round 2: fast enough); the word card | idle hint, corrective demonstrations |
| 1, 3, 5 intros | — | none ("say it" has no recognition; S3-3) | — | — |

## 3. Records and privacy
- Every attempt, event and evidence row has a device-generated UUID, a UTC
  timestamp, the child id and (except `adventure_open`) the session id; all
  are deleted with the child, and by a default reset.
- Nothing about the child is collected beyond the avatar and optional
  nickname (Stage 1). No audio, no free text from the child, no device
  identifiers beyond the random install id.
- Offline-first: everything is written to the local SQLite store at the
  moment it happens.

## 4. What Stage 3 implemented (2026-12-13)

Stopped point when Claude Code hit its limit: schema v2, `SessionRecorder`,
and `events?.` calls in the six games were already in the tree. The
`session_recorder` suite had not been seen to pass (its clock did not match
the store's clock, so `session_start` sorted after the play events). The
v1→v2 migration test was already rewritten and passes.

| PDF id | In this stage | Evidence |
|---|---|---|
| S3-4, S3-5, S3-12, S3-14, S3-15 | Attempt rows with id, child, activity, prompt, choice, correct, first-attempt, hint count, duration, timestamp | `session_recorder_test`, `progress_store_test` |
| S3-6 | Same choice within 300 ms is one attempt | `session_recorder_test` |
| S3-8–S3-11 | Engine event names in steps 2, 4, 6, 7, 8, 9; sink is the object the screen gives the game | `stage3_event_sink_test` plus the `events?.` calls in each `*_game.dart` |
| S3-2, S3-13, S3-19 | Phase `training`; gameplay writes no reading evidence | `session_recorder_test` "gameplay never writes reading evidence" |
| S3-16, S3-18 | Evidence rows validated (score 0/1/2, known probe kinds), once per child/probe/item/round | `progress_store_test` "reading evidence" |
| S3-17 | Lifecycle events except `observer_open` | `progress_store_test` session lifecycle; `adventureOpened()` on the path; `engine_start` when a step launches |
| S3-1 (retention), S3-3 UI, S3-7 timing, S3-18 UI, S3-21 | Not this stage | Left for Stage 4+ as listed in §1 |

Migration: a database created with schema v1 (profiles, rewards, checkpoints,
sessions, attempts) opens as v2 with those rows intact and accepts new
events (`progress_store_test`, "real migration v1 → v2").

Screens that receive the sink (path → screen → game): Thaloub Run, سَ
balloons, مَ factory, painting, letter bridge, sound trail. Intros (steps
1, 3, 5) are not given a sink.

Full suite on 2026-12-13, excluding the pre-existing hanging
`test/tmp_screenshot_test.dart`: **343 passed, 6 skipped, 0 failed**.
The screenshot file writes one PNG and then does not return (`toImage`
outside `tester.runAsync`).

