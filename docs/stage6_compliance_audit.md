# Stage 6 — MVP compliance audit (53 requirements) and QA report

> **Superseded for status (2026-12-14):** the definitive, PDF-traced list is `docs/mvp_completion_checklist.md`. All project audio is owner-owned (licensing is not a blocker); H-5 is closed by the manifest's `owned` status.


For the client and QA reviewers. Spec: `docs/Osratouna_Fatha_Bible_v2.pdf`
(35 pages). Code: `main` at `6c67631` + uncommitted working tree (nothing
staged or committed). Date: 2026-12-14.

Status meanings:
- **COMPLETE**: implemented and backed by tests/evidence in this environment.
- **COMPLETE (sim)**: as above, device evidence from the iOS simulator only.
- **PARTIAL**: part of the requirement is missing or unverifiable here.
- **UNVERIFIED**: implemented, but the acceptance needs hardware.
- **BLOCKED**: needs specialist content, human listening or a client decision.
- **DEVIATION**: differs from the PDF by an approved product decision.

Evidence names refer to tests under `test/` and logs under `docs/`.

## 1. Nine-step journey ↔ PDF

| Step | Screen | PDF engine / item | Tested by |
|---|---|---|---|
| 1 | رَ intro | Letter intro clip §10.2 | `intro_scene_sequence_test`, `intro_scene4_sequence_test`, `fth01_vocabulary_policy_test` |
| 2 | Thaloub Run | ENG-G02 `thaloob_run` (PDF Game 2) | `thaloob_run_checkpoint_test`, `ra_run_level_test`, `music_ducking_test`, sim step 2 |
| 3 | سَ intro | Letter intro clip | `seen_clip_audio_test`, vocabulary audit |
| 4 | سَ balloons | ENG-G01 `pop_catch` (rooftops skin) | `sa_balloon_*_test`, sim step 4 |
| 5 | Immersive session, exit not pressed by accident (p5) | COMPLETE | No bottom nav; the in-game home button needs a second tap within 2 s (first tap arms a ring) in all nine steps (`exit_guard_test`, `join_touch_test`, `trail_touch_test`) | child usability on devices |
| 6 | مَ factory | ENG-G01 `pop_catch` (factory skin) | `ma_factory_*_test`, sim step 6 |
| 7 | Magic painting | ENG-G01 `pop_catch` (paint bubbles = PDF Game 1, FTH-01-A1) | `paint_*_test`, sim step 7 |
| 8 | Letter bridge | ENG-G05 `wasl_magic` (PDF Game 3) | `join_*_test`, sim step 8 |
| 9 | Sound trail | ENG-G06 `sound_trail` (PDF Game 4) + meaning payoff | `trail_*_test`, sim step 9 |

All nine steps play to the end in `fth01_vocabulary_policy_test` (real
recording lengths) and resume after a process restart on the simulator
(steps 2, 4, 6, 7, 8, 9). Differences from the PDF: see
`docs/stage6_vocabulary_audit.md` §1.

### Manual validation (developer, 2026-12-14)

All nine gameplay steps were played and validated by the developer
personally. Simulator gameplay sessions are therefore not repeated; changes
since are covered by targeted automated tests. Changes made after that
validation, which the developer may want to re-check by hand: step 3 water
sounds, step 4 without رَ tokens, step 9 letter spacing / one-at-a-time
letter sounds / the independent-reading pause, the two-tap home button,
intro replay with skip.

## 2. The 53 requirements

| # | Requirement (PDF) | Status | Evidence / implementation | Remaining |
|---|---|---|---|---|
| 1 | App shell, Home with one CTA (p5, p7) | COMPLETE | `home_screen_test` | — |
| 2 | Home does not reveal the target word (p7, p14) | COMPLETE | Card words hidden (`kHomeShowsAdventureWords=false`), no iris label, «رَسَمَ» drawing art hidden until step 9 (`home_screen_test`) | P-1 visual sign-off |
| 3 | RTL path, current card on the right (p5, p7) | COMPLETE | path tests | — |
| 4 | ≤ 4 visible cards (p5) | DEVIATION | 9 cards by the client's journey; locked cards don't launch | P-6 |
| 5 | Immersive session, exit not pressed by accident (p5) | COMPLETE | No bottom nav; the in-game home button needs a second tap within 2 s (first tap arms a ring) in all nine steps (`exit_guard_test`, `join_touch_test`, `trail_touch_test`) | child usability on devices |
| 6 | Four MVP engines, production quality (p5, p9–13) | PARTIAL | Four engines load packs; logic tested | PERF-01 and device checks |
| 7 | G01 hear/catch, funny distractor, no X (p10) | COMPLETE | Distractors in steps 6 (رَ/سَ cubes) and 7 (bubbles); step 4 shows سَ only by client decision (2026-12-14), the engine keeps decoy support (tested with a test pack) | — |
| 8 | G01 first attempt before any hint; events (p10) | COMPLETE | `event_order_playthrough_test`, `session_recorder_test` | — |
| 9 | G02 auto-run, jump, wrong = 0.5–1 s bounce, no game over (p11, p14) | COMPLETE | Distractor orbs → 0.7 s slow-down (fixture); step 2 has رَ only (D-RUN-01) | P-5 conflict documented |
| 10 | G02 resume from checkpoint (RUN-01) | COMPLETE (sim) | `thaloob_run_checkpoint_test`; sim step 2 two-process | physical devices |
| 11 | G05 RTL join, ر separate, س+م join, morph (WASL-01) | COMPLETE | Joining from Unicode (`arabic_joining.dart`); `join_game_test`, `content_pack_test` | — |
| 12 | Logical drag order not mirrored (RTL-01) | COMPLETE | step 8/9 tests; `arabic_shaping_golden_test` RTL check | — |
| 13 | Arabic golden cases رَسَمَ، مَسَكَ، دَفَعَ، وَقَفَ، أَكَلَ، يَ (AR-01) | PARTIAL | `test/golden/arabic_shaping_golden_test.dart` (joining at 4 sizes, fatha position, RTL, reviewed image) | on-device check (p29 "on target devices") |
| 14 | G06 slide right→left, units sound once, blend (p13) | COMPLETE | `trail_game_test` | — |
| 15 | G06 independent pass without sound (p14) | COMPLETE | Step 9 «read alone» phase after round 4: the word alone, «دَوْرُكَ الآن!», no voice, no letter sounds, no hint, no guide, no canvas (`trail_game_test` independent reading) | — |
| 16 | Tracing ≠ reading evidence; observer records independent reading (p3, p13, p28) | COMPLETE | Gameplay never writes evidence; the adult scores the step 9 independent reading (`FTH-01-post-game4`, kind `cold_read`) behind the gate (`trail_independent_read_test`, `mastery_retention_test`) | transfer words: #37 |
| 17 | Observer hidden behind adult gate, 0/1/2 + duration + note (OBS-01) | COMPLETE | `cold_read_screen_test`, `retention_review_screen_test` | — |
| 18 | Cold read with no audio and no meaning image (PROBE-01) | COMPLETE | Baseline (before the path) and post-Game-4 read (before the meaning picture): text only, no audio, no picture, no hint (tests) | transfer probe content: #37 |
| 19 | Meaning payoff only after measurement (p7, p15, p27) | COMPLETE | The independent reading precedes round 5 (the painting); restore at round 5 goes to the reading first; Home art hidden until step 9; step 1 example removed | — |
| 20 | Reward: stars + one celebration, then save (p5) | COMPLETE | progress tests; sim runs | — |
| 21 | Reward not re-granted on replay (REWARD-01) | COMPLETE | UNIQUE + tests; event test: one `reward_granted` | — |
| 22 | One Audio Manager, no overlapping speech (AUDIO-01) | COMPLETE | `VoiceLineDirector` / `playIntroVoice`; max-in-flight 1 in tests | device rapid-tap check |
| 23 | Music ducks under speech; SFX below voice (p27) | COMPLETE | Steps 2, 4 (`music_ducking_test`), 5–9 (sound tests); 1, 3 have no bed | — |
| 24 | Preload; failure → retry, never freezes (p27) | COMPLETE | `AudioManager.preload` (`audio_preload_test`); voice fallback timers; silent slots | device check |
| 25 | Separate files per phoneme/word/instruction/… (p15, p27) | COMPLETE | Manifest types | — |
| 26 | Human Fusha voice, no TTS (p27) | COMPLETE | All recordings human; no TTS | H-1…H-3 content checks |
| 27 | Timing markers independent of animation delays (p27) | PARTIAL | Voice onset/offset measured for every speech file (manifest `voiceOnsetMs/voiceOffsetMs`); letters carry them in the pack; step 9's blend uses them (`content_pack_test`) | other beats still use fixed delays (T-2) |
| 28 | Airplane Mode from a clean install (OFF-01) | UNVERIFIED | All assets bundled; no HTTP/socket code in `lib/`; no network in the session | device test 1 |
| 29 | ContentPack JSON + AssetManifest with checksums (CONTENT-01) | COMPLETE | 265-asset manifest, checksums, missing-file check (`content_pack_test`) | H-5 approvals |
| 30 | Local store with migrations (p24) | COMPLETE | SQLite v3 (`progress_store_test`, `mastery_retention_test` v2→v3) | — |
| 31 | Engine registry + contract (p23) | COMPLETE | `EngineRegistry`; `docs/engine_architecture.md` | — |
| 32 | Second fixture, no engine code change (DATA-01) | COMPLETE | `fixture_2.1.0`: كَ/مَ/شَ in paint, other decoys, run distractors, Unicode joins, tinted skins (`content_pack_test`) | — |
| 33 | Attempt log: firstAttemptCorrect, hintCount, durationMs (EVENT-01) | COMPLETE | `session_recorder_test`, `progress_store_test` | — |
| 34 | Force-close resumes the right checkpoint (SAVE-01) | COMPLETE (sim) | Unit + widget + 12 two-process simulator runs (steps 2, 4, 6, 7, 8, 9); v1 saves of steps 4/6 migrate | physical devices; T-3 opening stories |
| 35 | Rapid tap → no double attempt (TAP-01) | COMPLETE | 300 ms guard (`session_recorder_test`) | — |
| 36 | Minimum events (p28 §11.1) | COMPLETE | All 13 events, order verified (`event_order_playthrough_test`) | — |
| 37 | Mastery separate from success; 48-h retention (p3, p24, p26, p28) | PARTIAL | Mastery rows (PDF fields), 48-h review with adult scoring, resume, isolation, persistence (`mastery_retention_test`, `retention_review_screen_test`) | S-1 transfer word; S-2/S-4 operational rules; week review |
| 38 | Short voice + hand cue, no paragraphs (p8, p27) | PARTIAL | Hand cues in steps 8–9 | T-7 |
| 39 | Hint after 2 errors or 4–6 s idle; never in a cold probe (p8, p10) | COMPLETE | 5 s in steps 4, 6, 7, 8, 9; 2-error hints; probes have no hints | — |
| 40 | Immediate, physical feedback; no "Correct!" modal (p8) | COMPLETE | — | — |
| 41 | No punishment, no game over (p3, p11) | COMPLETE | — | — |
| 42 | Every correct answer changes the world (p3) | COMPLETE | — | — |
| 43 | No letter as distractor before it is introduced (p3, p22) | COMPLETE | Pack validator `introduced` lists; step 2 رَ only | S-3 card words |
| 44 | Arabic from Unicode with a tested font, no rasterized words (p15, p22) | PARTIAL | Logical Unicode enforced by the validator; shaping tested on host | device check |
| 45 | Touch targets ≥ 48 dp, phone + tablet landscape (UI-01) | PARTIAL | Home buttons ≥ 48 dp at 667×375 … 1366×1024 in 8 games (`touch_targets_test`); intro skip 56 dp; layout tests | tablet/phone devices |
| 46 | Thaloub never covers the letter (p27) | PARTIAL | Tested in steps 8–9 | device test 7 |
| 47 | Short child text, no technical microcopy (p27) | COMPLETE | — | — |
| 48 | Letter intro template, no example word (p27 §10.2) | COMPLETE | Steps 1, 3, 5 letters only (tests) | H-1 listening |
| 49 | Intro 15–22 s, first time only, skippable replay (p8, p27) | PARTIAL | First visit plays in full; a completed intro can be replayed from its card with a 56 dp skip button; per child; interrupted visits replay in full (`intro_first_time_test`) | length: step 1 host estimate ≈ 24 s; device timing |
| 50 | Session 6–9 min; rhythm change every 20–60 s (p3, p7) | UNVERIFIED | Not measurable on host (real-time timers) | device test 12 |
| 51 | Thaloub states incl. "draw" (p15) | PARTIAL | idle/enter/run/jump/stumble/celebrate present | T-6 |
| 52 | Device matrix + profile/release performance (PERF-01) | UNVERIFIED | Simulator debug only | `docs/stage6_device_test_plan.md` |
| 53 | Deliverables: build, repo history, docs, assets + licences, QA report, known issues (p6, p31) | PARTIAL | Docs, manifest, licences, this QA report; no release artifact built (skipped at the client's request) | build, T-4 signing, T-5 commits |

### Totals (53) — after the closing phase (2026-12-14)

| Status | Count | Rows |
|---|---|---|
| COMPLETE | 36 | 1, 2, 3, 5, 7, 8, 9, 11, 12, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 29, 30, 31, 32, 33, 35, 36, 39, 40, 41, 42, 43, 47, 48 |
| COMPLETE (sim) | 2 | 10, 34 |
| PARTIAL | 11 | 6, 13, 27, 37, 38, 44, 45, 46, 49, 51, 53 |
| UNVERIFIED | 3 | 28, 50, 52 |
| NOT IMPLEMENTED | 0 | — |
| DEVIATION | 1 | 4 |
| **Total** | **53** | |

What keeps each PARTIAL row open: device evidence (6, 13, 44, 45, 46, 49),
specialist content (37: transfer bank; mastery rules), remaining code
(27 fixed delays, 38 hand cues steps 1–7, 51 "draw" state), delivery
(53: signing, commits, build). Earlier: Stage 6 first pass 31 / 2 / 15 /
3 / 1 / 1; Stage 5: 27 COMPLETE / 20 PARTIAL / 3 NOT IMPLEMENTED / 3
UNVERIFIED.

## 3. QA by PDF acceptance ID (p29)

| ID | Result here | How |
|---|---|---|
| OFF-01 | Not run (needs device in Airplane Mode) | Static: no network code; all assets bundled |
| AR-01 | Pass on host (macOS, Cairo) | `arabic_shaping_golden_test` (9 tests) |
| WASL-01 | Pass | `join_game_test`, frames |
| RTL-01 | Pass | step 8/9 tests, golden RTL check |
| AUDIO-01 | Pass (host) | max one voice in flight in every voice test |
| TAP-01 | Pass | `session_recorder_test` |
| RUN-01 | Pass (host + simulator) | runner tests; sim step 2 |
| SAVE-01 | Pass on iOS simulator (6 engines' steps) | `docs/stage6_evidence/step{2,4,6,7,8,9}_device_run{1,2}.log` |
| PROBE-01 | Pass (baseline and post-Game-4 read) | `cold_read_screen_test`, `trail_game_test`, `trail_independent_read_test` |
| EVENT-01 | Pass | `session_recorder_test`, `event_order_playthrough_test` |
| REWARD-01 | Pass | progress tests; one `reward_granted` per step |
| CONTENT-01 | Pass | `content_pack_test` (manifest checksums, no missing asset) |
| DATA-01 | Pass | `content_pack_test` fixture |
| PERF-01 | Not run | needs profile/release on the device matrix |
| UI-01 | Partial (host layouts) | layout tests at 874×402 … 1668×1042; no device |
| OBS-01 | Pass | adult gate widget tests |

## 4. Test runs (2026-12-14)

- `flutter test test` (all unit, widget, golden, screenshot tests):
  **437 passed, 6 skipped, 0 failed** (after the 2026-12-14 client fixes; first pass: 418). The 6 skips are the pre-existing
  Home-layout golden tests (`skip: true`, no CI baselines).
- `flutter analyze`: **0 errors, 1 warning** (pre-existing unused variable,
  `lib/character/thaloob/thaloob_stage.dart:151`), 78 style infos.
- iOS simulator (iPhone 17 Pro), two processes per step with
  `--no-uninstall`: steps 2, 4, 6, 7, 8, 9 — **12/12 runs passed**; each
  restored the saved position and finished; the second child untouched.
- Physical iOS: none. Android: none (see device test plan).
