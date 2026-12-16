# Osratouna Fatha — MVP gap analysis against the Production Bible v2

Source: `docs/Osratouna_Fatha_Bible_v2.pdf` (35 pages, read in full; text
extracted with pypdf). Page numbers below are the PDF's own page numbers.
Audit date: 2026-12-13. Code state: branch `main`, HEAD `6c67631`, plus the
uncommitted working tree (nothing was committed).

The client's approved product journey is the **nine-step path** (Steps 1–9).
The PDF's four MVP engines are evaluated as underlying requirements, not as a
screen structure the app must return to.

Status meanings: **COMPLETE** = implemented and backed by evidence (tests,
rendered frames or simulator footage). **PARTIAL** = implemented but missing
part of the requirement or its verification. **NOT IMPLEMENTED** = missing.
**UNVERIFIED** = possibly works, but no evidence either way.

## 1. What the PDF requires (summary)

1. **Objective (p3–4, p35).** A game-first experience: the child plays with
   Thaloub while learning happens; the team gets *separable evidence* of
   learning (sound discrimination, joining, blending, an independent reading
   attempt). Success = a new child enters, understands, plays, finishes
   without feeling it is a worksheet, works offline, resumes where it left
   off, logs attempts, and has no code specific to one word.
2. **Age and learning goal.** Ages 4–6 (p12: "مناسب لعمر 4–6"). FTH-01
   رَسَمَ teaches رَ، سَ، مَ; hidden goal: discriminate the three sounds, link
   them to their symbols, understand that ر does not join the letter after
   it while س joins م, blend رَ-سَ-مَ, then an independent reading attempt
   (p14, p17).
3. **Engines (p5, p9–13).** MVP: ENG-G01 Pop & Catch, ENG-G02 Thaloob Run,
   ENG-G05 Al-Wasl Magic, ENG-G06 Sound Trail/Blend. G03 Search & Discover
   and G04 Drag & Build are designed but deferred (not required for MVP).
4. **Arabic (p3, p13, p22).** Logical Unicode as the source (no presentation
   forms, no PNG words); non-joiners ا د ذ ر ز و behave correctly in the
   engine; golden tests mandatory; no distractor letter before it has been
   introduced; no word without approved Fusha, full diacritics and an
   age-appropriate meaning.
5. **Progression (p7, p14–15).** Home (one CTA «هَيّا نُكمِل», no target
   word shown) → Fatha path (RTL) → mission open → Games 1–4 → Observer cold
   read (no model audio, no meaning image) → meaning payoff → micro reward.
   Hidden sequence: exposure → easy success → retrieval → application →
   shaping/joining → guided blend → independent evidence → meaning payoff →
   spaced review.
6. **Audio (p5, p27).** One Audio Manager; one instructional speech channel;
   a new prompt stops or waits for the old one, never overlaps; music ducks
   under speech; SFX shorter/quieter than phonemes; preload before
   audio-sensitive interaction; failure gives a retry and never freezes the
   session; separate files per phoneme/word/instruction/hint/success/retry/
   SFX/music; timing markers not hard-coded in animation; human Fusha voice
   (no TTS in the final build).
7. **Offline (p5–6, p24, p29 OFF-01).** FTH-01 runs completely in Airplane
   Mode from a clean install; content pack is local; the session never
   depends on the network.
8. **Saving (p5–6, p23–26, p29).** ContentPack JSON (versioned) +
   AssetManifest + local store (SQLite or equivalent with migrations) +
   Attempt log (attemptId, firstChoice, correct, hintCount, durationMs…) +
   Checkpoint (adventureId, activityId, engineState, rewardGranted) +
   ReadingEvidence + Mastery; force-close returns to the right checkpoint
   (SAVE-01); reward not granted again on replay (REWARD-01).
9. **Interaction and feedback (p3, p8, p27).** Short voice line + hand cue,
   no text paragraphs; hint after two practice errors or 4–6 s idle, never in
   a cold probe; immediate, physical, short feedback, no "Correct!" modal; no
   punishment, no game over; every correct answer changes the world; touch
   targets ≥ 48 dp; works on phone and tablet landscape; Thaloub never covers
   the letter in the teaching moment; no technical microcopy.
10. **Other (p5–6, p23, p29–31).** Engine registry and a reusable engine
    contract (config in, events out, snapshot/restore); a second fixture pack
    proving data-driven reuse with no engine code change (DATA-01); analytics
    events per engine; Observer Mode hidden from the child (OBS-01); device
    matrix incl. Android low/mid phones and a tablet, performance measured in
    profile/release (PERF-01); deliverables: installable build, repo with
    history, docs, asset manifest with licences, QA report per acceptance ID,
    known-issues list.

## 2. How the nine steps map onto the PDF engines

| Step | Game in the app | PDF engine / beat it covers |
|---|---|---|
| 1 | رَ intro (Flame scene) | Letter intro clip (§10.2) |
| 2 | Thaloub Run (Flame runner) | ENG-G02 Thaloob Run |
| 3 | سَ intro | Letter intro clip |
| 4 | سَ balloons (pop) | ENG-G01 Pop & Catch |
| 5 | مَ intro | Letter intro clip |
| 6 | مَ factory (catch on a conveyor) | ENG-G01 Pop & Catch (second skin) |
| 7 | Paint (letter bubbles colour a canvas) | ENG-G01-style sound → symbol practice / the "magic painting" mission |
| 8 | Letter bridge (join stones) | ENG-G05 Al-Wasl Magic |
| 9 | Sound trail (valley) | ENG-G06 Sound Trail / Blend + meaning payoff |

All four MVP engine mechanics are represented. None is a reusable,
config-driven engine: each step is a bespoke Flame game with رَسَمَ and its
letters in code. `lib/engines/pop_catch`, `wasl_magic`, `sound_trail`,
`drag_build` and `search_discover` contain only a README.

## 3. Traceability matrix

| # | Original MVP requirement | PDF ref | Relevant step(s) | Current implementation evidence | Status | Remaining work |
|---|---|---|---|---|---|---|
| 1 | Flutter app shell, mini Home with one CTA «هَيّا نُكمِل» | p5 §2.1, p7 | Home | `home_screen.dart` CTA `HomeStrings.cta`; `home_screen_test.dart` | COMPLETE | — |
| 2 | Home must not reveal the target word | p7, p14 | Home | The iris transition from Home shows `HomeStrings.wordRasama` («رَسَمَ») as its label | PARTIAL | Replace the transition label (client decision) |
| 3 | RTL Fatha path; current card on the right | p5, p7 | Path | `app.dart` wraps in `TextDirection.rtl`; path tests | COMPLETE | — |
| 4 | Path shows ≤ 4 cards, others locked/"soon" | p5 | Path | Stage 1: locked cards don't launch (`progress_persistence_test` "production lock"); `unlockAllCards` is QA-only (`--dart-define=QA_UNLOCK_ALL=1`) and impossible in release (`QaConfig`, unit test). 9 cards shown by the client's nine-step decision | PARTIAL | Card count (9 vs ≤ 4) is a client decision |
| 5 | Immersive session: no bottom nav, simple exit not pressed by accident | p5 | All | Full-screen games with a home button; no bottom nav. No test for accidental exit | PARTIAL | Decide/verify accidental-exit protection |
| 6 | Four MVP engines at production quality | p5, p9–13 | 2, 4, 6, 8, 9 | Stage 5: Pop & Catch, Thaloob Run, Al-Wasl and Sound Trail each load a content pack (`content_pack_test`). Mechanics remain the existing games | PARTIAL | Goldens, the silent Step 9 round, and other production gaps in rows 13 and 15 |
| 7 | G01 Pop & Catch: hear a sound, catch moving targets; distractor funny, no X; no right/wrong screen | p10 | 4, 6, 7 | `sa_balloon_game.dart`, `ma_factory_game.dart`, tests `sa_*`, `ma_*` | COMPLETE | — |
| 8 | G01 acceptance: first attempt saved before any hint; analytics events | p10 | 4, 6 | Stage 3: `SessionRecorder` writes `first_attempt` before any `hint_shown` (`session_recorder_test`). Steps 4, 6 and 7 emit `game_start`, `prompt_played`, `target_hit`, `distractor_hit`, `hint_shown`, `round_complete`, `game_complete`. The path passes that sink into each game (`stage3_event_sink_test`) | COMPLETE | — |
| 9 | G02 Run: auto-run, tap to jump, collect correct; wrong = 0.5–1 s bounce/slow; no game over | p11, p14 | 2 | `ra_runner_screen.dart`/`thaloob_run_game.dart`; runner tests | COMPLETE | — |
| 10 | G02 acceptance: resume from checkpoint | p11, p29 RUN-01 | 2 | Stage 2: a checkpoint at every catch of رَ (distance, caught, misses, coins); restore continues the same level from that place with the caught letters, passed objects gone, the countdown again, then to the finish (`thaloob_run_checkpoint_test`, `step_resume_test`; iOS simulator two-process run `integration_test/step2_resume_1/2`) | COMPLETE | Physical-device re-check in Stage 6 |
| 11 | G05 Al-Wasl: RTL join, ر separate, س+م joined, visible morph 250–450 ms, audio per unit | p13, p14, p29 WASL-01 | 8 | `join_game.dart`; `join_game_test.dart` (link that holds / snaps / ر never holds); frames show fused «سم» | COMPLETE | — |
| 12 | G05: drag order logical, not mirrored | p22, p29 RTL-01 | 8, 9 | Step 8 "either direction" test; Step 9 right-to-left tests | COMPLETE | Only for Steps 8–9 |
| 13 | G05 golden tests for رَسَمَ، دَفَعَ، وَقَفَ، أَكَلَ, يَ | p13, p22, p29 AR-01 | 8 | Golden tests exist but are `skip: true` (5); other words not covered | NOT IMPLEMENTED | Enable goldens; add the five cases |
| 14 | G06 Sound Trail: finger right→left, each unit lights and sounds once, then the blend | p13, p14 | 9 | `trail_game.dart`; tests "sliding right to left…", "the blended word…" | COMPLETE | — |
| 15 | G06 independent pass: same word **without** sound, «دَوْرُك الآن» | p14 | 9 | Round 3 ("alone") removes the guides but still plays the letter sounds and the word | PARTIAL | Silent independent round (client decision) |
| 16 | Tracing success is not reading evidence; observer records independent reading | p3, p13, p28 | 9 | Stage 3: gameplay stays `training` and writes no evidence (`session_recorder_test`, `cold_read_test`). Stage 4: an adult can record score 2/1/0 for a baseline read of «رَسَمَ» before step 1. That is not the post-training independent read the PDF places after Game 4 | PARTIAL | Post-training cold read still not in the PDF's slot; transfer bank missing |
| 17 | Observer Mode hidden for the adult (gate), score 0/1/2 + duration + note | p5, p14, p28, p29 OBS-01 | — | Stage 4: long-press gear + sum, then «قراءة باردة قبل الخطوة ١». A normal tap does not open it (`cold_read_screen_test`). Score 0/1/2, duration, optional note; score 3 refused (`cold_read_test`) | COMPLETE | — |
| 18 | Cold read with no word audio and no meaning image before it | p7, p28, p29 PROBE-01 | — | Stage 4 baseline of «رَسَمَ» before step 1: text only, no audio control, no picture (`cold_read_screen_test`). Client placement is before step 1, not after Game 4. Transfer words are not approved | PARTIAL | PDF order (after Game 4, before the meaning picture) is not built; transfer bank blocked |
| 19 | Meaning payoff only after measurement (Thaloub draws; رَسَمَ heard once) | p7, p15, p27 §10.3 | 9 | Step 9 round 5 paints the picture after the reading | PARTIAL | No measurement precedes it; Step 1 intro says «رَسَمَ» early (p14 says don't, if later measured) |
| 20 | Reward: stars + one celebration, then save progress | p5 | All | Stage 1: one path star per completed step saved in SQLite with the step, in one transaction; shown on Home and the path; end-of-path celebration only on first completion; survives an app restart (unit restart test; device run 1→2 on the iOS simulator) | COMPLETE | — |
| 21 | Reward not re-granted on replay | p15, p29 REWARD-01 | All | Stage 1: UNIQUE(child, policy, adventure, step) in the database + `INSERT OR IGNORE`; tests: completing twice, twice at once, all nine twice ⇒ ≤ 9; DB refuses a manual second reward | COMPLETE | — |
| 22 | One Audio Manager; no overlapping instructional audio | p5, p27, p29 AUDIO-01 | All | `VoiceLineDirector` + `AudioManager` single voice; tests assert max one line in flight (Steps 5, 7, 8, 9) | COMPLETE | — |
| 23 | Music ducks under speech; SFX quieter than phonemes | p27 | 2, 4–9 | Mixers duck while `voice.speaking` (`sound.frame(speaking:)`); not asserted by a test for every step | PARTIAL | Add ducking assertions |
| 24 | Preload before audio-sensitive play; failure → retry, never freezes | p27 | All | Fallback durations keep the story moving if a player hangs (`playIntroVoice(fallback:)`); no explicit preload or retry UI | PARTIAL | Preload pass; retry behaviour |
| 25 | Separate audio files per phoneme/word/instruction/hint/success/retry/SFX/music | p15, p27 | All | Separate files per line in `assets/GamePlay1–7`, `assets/audio/*` | COMPLETE | — |
| 26 | Human Fusha voice, no TTS | p27 | All | All 42 Step 8/9 lines and earlier steps are human recordings | COMPLETE | — |
| 27 | Timing markers independent of hard-coded delays | p27 | All | Measured durations + lip-sync tables per recording; many beats still use fixed `_later(...)` delays | PARTIAL | Move to markers if required |
| 28 | Works offline / FTH-01 complete in Airplane Mode from a clean install | p5–6, p24, p29 OFF-01 | All | All assets bundled; no network code in use (`ra_html_host.dart` is unused). **No Airplane-mode run was performed** | UNVERIFIED (pending physical-device Airplane Mode check) | Clean-install Airplane-mode run on a device |
| 29 | ContentPack JSON (versioned) + AssetManifest with checksums | p5, p25–26, p29 CONTENT-01 | — | Stage 5: `assets/content/fatha_2.0.0.json` and `fixture_2.0.0.json`, document sha256, and a manifest of the three letter recordings with file checksums (`content_pack_test` verifies the files) | PARTIAL | Scene art, skins and the other voice lines stay in the app bundle, not in the pack manifest |
| 30 | Local store (SQLite or equivalent) for Attempt/Checkpoint/ReadingEvidence | p24 | — | Schema v2. Checkpoints, attempts, events, and reading evidence are in the same SQLite store. Evidence is written by the adult cold-read (`finishColdRead`) and never by a game. No second database | COMPLETE | — |
| 31 | Engine registry + engine contract (config, events, snapshot/restore) | p23 | — | Stage 5: `EngineRegistry.open` plus the four engine ids. Each game takes its activity from the pack, keeps its event sink, and keeps snapshot/restore. The nine-step screens stay the journey | COMPLETE | — |
| 32 | Second fixture pack: change letters/audio/skin with no engine code change | p5–6, p26, p29 DATA-01 | — | Stage 5: `fixture_2.0.0` plays on all four engines. Letters, skin id and (for balloons) counts differ. Trail reads its letter-audio paths from the pack. No second copy of the game classes (`content_pack_test`) | COMPLETE | — |
| 33 | Attempt log: firstAttemptCorrect, hintCount, durationMs saved locally | p6, p25, p29 EVENT-01 | — | Stage 3: SQLite `attempts` via `SessionRecorder`. Fields include attemptId, childId, activityId, promptId, first choice, correct, isFirstAttempt, hintCount, durationMs, timestamp. First vs retry survives a new launch; a reset makes the next one first again (`session_recorder_test`, `progress_store_test`) | COMPLETE | — |
| 34 | Force-close at any point resumes at the correct checkpoint | p6, p15, p23, p26, p29 SAVE-01 | All | Stage 1: steps, stars, current card survive a restart; open sessions are closed as `interrupted`. Stage 2: round-level checkpoint + real restore in all six round-based games (steps 9, 8, 7, 4, 6, 2) — round, world state (monuments, bridge, painting, rooftop, hall/cart, run position), in-round choices — refusing invalid/outdated checkpoints; intros (1, 3, 5) restart from the beginning; completion clears the checkpoint, reward once, other child untouched. Evidence: per-game unit tests, path-level widget tests, and a two-process kill → relaunch → restore → finish run per game on the iOS simulator (`docs/stage2_evidence/`). Not saved: a gesture in progress at the kill; a game's opening story before its first round (restarts) | COMPLETE | Verified on the iOS simulator only: physical iPhone/iPad and Android force-close checks are in Stage 6 |
| 35 | Rapid tap does not create a double attempt | p6, p29 TAP-01 | 4–9 | Input locks remain. Stage 3: the same choice on the same prompt within 300 ms is not stored (`SessionRecorder.doubleTapMs`; `session_recorder_test`) | COMPLETE | — |
| 36 | Analytics/minimal events (session_start … session_end) | p10–13, p28 | — | Stage 3 lifecycle and engine events, plus Stage 4 `observer_open` and `observer_score` on the cold-read (`cold_read_test`) | COMPLETE | — |
| 37 | Mastery separate from success; spaced review after 2 days / 48 h | p3, p24, p28 | — | Not present | NOT IMPLEMENTED | Later phase (PDF marks mastery policy as later) |
| 38 | Short voice instruction + hand cue; no text paragraphs | p8, p27 | 8, 9 (others) | Hand guidance added this session to Steps 8–9 (`hand_guide.dart`, `hand_guide_test.dart`); other steps use voice + their own pointers | PARTIAL | Steps 1–7 not re-audited for hand cues |
| 39 | Hint after 2 practice errors or 4–6 s idle; never in a cold probe | p8, p10 | 4, 6–9 | Idle hints at 7 s (Steps 4, 7, 8, 9) and 8 s (Step 6); error-based help in 8–9 | PARTIAL | Idle timing outside 4–6 s (client to confirm) |
| 40 | Feedback immediate, physical, short; no "Correct!" modal | p8 | All | In-world reactions; no modals (frames) | COMPLETE | — |
| 41 | No punishment, no game over; error redirected within play | p3, p11 | All | Gentle errors; tests "nothing lost" (Step 9), snaps (Step 8) | COMPLETE | — |
| 42 | Every correct answer changes the world | p3 | All | Monuments wake, bridge builds, painting colours (frames) | COMPLETE | — |
| 43 | No distractor letter before it is introduced | p3, p22 | 4, 6, 9 | Distractors use only ر/س/م after their intros; Step 9 cards are سَمَرَ/مَرَسَ | COMPLETE | — |
| 44 | Arabic shown from Unicode with a tested font; no rasterized words | p15, p22 | All | Words drawn from strings with bundled fonts; goldens skipped; no on-device check of all target devices | PARTIAL | See #13; device check |
| 45 | Touch targets ≥ 48 dp; phone and tablet landscape | p27, p29 UI-01 | All | Buttons ≥ 46 design-px radius; Step 8/9 layout tests at 874×402, 932×430, 1024×768, 1366×1024, 1668×1042. **No real landscape iPad run** | PARTIAL | iPad landscape on a device/visible simulator |
| 46 | Thaloub never covers the letter in the teaching moment | p27 | 8, 9 | Layout tests assert separation in Steps 8–9 | PARTIAL | Other steps unverified |
| 47 | Short child text, no technical microcopy | p27 | All | «دَوْرُكَ الآن!», «ممتاز!»; no scores shown | COMPLETE | — |
| 48 | Letter intro: Thaloub enters → letter + fatha → 2–3 clear repetitions → «دَوْرُك الآن» + 2–3 s silence → play | p27 §10.2 | 1, 3, 5 | All three intros do this (tests `seen_clip_audio_test`, `ma_intro_story_test`); Steps 3 and 5 no longer add a vocabulary word | PARTIAL | Step 1 still adds «رَسَمَ» (client decision) |
| 49 | Intro 15–22 s, first time only, replay skippable | p8, p27, p34 | 1, 3, 5 | Durations not measured against 15–22 s; first-time-only/skip not implemented | UNVERIFIED | Measure; decide |
| 50 | Session target 6–9 min; rhythm changes every 20–60 s | p3, p7 | All | Steps 8 and 9 each ≈ 2.3–2.5 min; whole path not timed | UNVERIFIED | Time a full path run |
| 51 | Thaloub states: idle, enter, run, jump, stumble/bounce, celebrate, draw | p15 | All | Fox actor performances seen in frames (enter, run, jump, teeter, celebrate); "draw" not verified | PARTIAL | Verify/implement draw |
| 52 | Device matrix incl. Android phones + tablet; performance in profile/release | p29 §12.1, PERF-01 | All | Only iOS simulator (debug) runs | NOT IMPLEMENTED | Device QA |
| 53 | Deliverables: installable build, repo with history, docs, asset list + licences, QA report, known issues | p6, p31 | — | Repo has one initial commit; most work uncommitted; SFX credits exist; no QA report per acceptance ID | PARTIAL | Commit history, build, QA report |


## 4. Totals

Counted over the 53 requirements above:

| Status | Count | Share |
|---|---|---|
| COMPLETE | 27 | 51% |
| PARTIAL | 20 | 38% |
| NOT IMPLEMENTED | 3 | 6% |
| UNVERIFIED | 3 | 6% |

(After Stage 5, 2026-12-13. After Stage 4: 25 / 19 / 6 / 3. After Stage 3: 23 / 19 / 8 / 3.)

## 5. Verdict

**The four engines now load versioned content packs. The PDF MVP is still not finished.** A child can play the full nine-step رَسَمَ journey. Progress, stars, round checkpoints, training attempts and the baseline cold read are saved on the device. The same four engines can also load a second fixture pack. Still open: the PDF's cold read after Game 4, the transfer-word bank, the 48-hour probe, Airplane Mode, Arabic goldens, and device QA.

### Critical blockers (MVP Definition of Done, p6)
1. ~~No persistence~~ — Stage 1 saves step progress and one-time rewards per child (REWARD-01 complete); Stage 2 adds round-level checkpoints and restore in all six round-based games (SAVE-01, RUN-01 complete on the iOS simulator; physical-device check in Stage 6).
2. ~~No Attempt log~~ — Stage 3 saves first attempt, retries, hints and duration locally (EVENT-01, TAP-01). Reading evidence is not inferred from play.
3. ~~No Observer Mode~~ — Stage 4 adds an adult-gated baseline cold read before step 1. The PDF's post-Game-4 probe and the transfer-word bank are still open (OBS-01 gate is in; PROBE-01 placement differs from the PDF).
4. ~~No ContentPack/JSON or fixture proving data-driven reuse~~ — Stage 5 loads both packs through the four engines (DATA-01). The asset manifest covers the letter recordings the packs name; the rest of the art and voice stays in the app bundle (CONTENT-01 partial).
5. Offline (Airplane Mode, clean install) never tested (OFF-01).
6. Golden Arabic shaping tests disabled (AR-01).
7. ~~`unlockAllCards = true`~~ — Stage 1: QA-only define, impossible in release.

### Non-critical improvements
- Independent Step 9 round without sound (#15); idle hint 4–6 s (#39).
- Home transition label shows «رَسَمَ» (#2); Step 1 intro says «رَسَمَ» (#19, #48).
- Ducking/preload assertions; timing markers; Thaloub "draw" state.
- Pre-existing failing tests (`tmp_screenshot_test` hang, Step 1 audio-session test).

### Prioritised plan
1. Local store + Checkpoint + path progress persistence + reward-once (blockers 1).
2. ~~Attempt log with firstAttempt/hints/duration from Steps 2, 4, 6–9~~ — Stage 3.
3. ~~Observer gate + cold read beat + ReadingEvidence~~ — Stage 4 baseline only. Transfer bank and the PDF's after-Game-4 slot remain.
4. Airplane-mode clean-install run on iPhone and iPad, then Android (blocker 5, PERF-01).
5. Golden tests for the five Arabic cases; switch off `unlockAllCards` (blockers 6–7).
6. ~~ContentPack JSON for one game + a fixture pack~~ — Stage 5, all four engines.
7. QA report per acceptance ID; commit history.

### Needs client clarification
- The nine-step screens stay. They do not replace the engine/registry requirement: Stage 5 loads pack config into the four engines underneath those screens.
- Where the Observer cold read sits: the client placed a baseline before step 1. The PDF still describes one after Game 4, before the meaning picture. Both are not built as the PDF sequence. Transfer words still need a specialist list.
- Should Step 1's «… مِثْلَ رَسَمَ» line and the Home transition label stay (the PDF says the target word should not be revealed/pronounced before measurement)?
- Should Step 4's samaka round and Step 6's banana stage stay (vocabulary inside gameplay, not intros)?
- Idle hint timing: keep 7–8 s or use the PDF's 4–6 s?
- Card count on the path (PDF: ≤ 4 visible).

## 6. Requirements added by the client's nine-step decision (not in the PDF)
- Nine separate steps instead of four games inside one adventure.
- Separate letter intros per letter as steps (the PDF has letter clips but not as path steps).
- Step 7 paint game, Step 8 bridge and Step 9 valley stories as their own worlds.
- Letters-only teaching in the intros (Dec 2026 correction) — consistent with the PDF's intro template.
- Animated hand guidance in Steps 8–9 (Dec 2026 request) — consistent with the PDF's "hand cue" (p8).

## 7. Stage log

### Stage 1 — 2026-12-13: SQLite, child profiles, step progress, one-time rewards, replay fix, production lock
- Design: `docs/persistence_design.md` (schema v1, rules, reset/delete).
- Code: `lib/data/local_store/` (SQLite + in-memory QA store, migrations,
  recovery), `lib/data/repositories/progress_repository.dart`,
  `lib/domain/progress/`, `lib/app/{progress_scope,qa_config,open_progress}.dart`,
  `lib/features/profiles/` (launch picker, adult gate, adult area), path and
  Home wired to the store.
- Tests: `test/unit/progress_store_test.dart` (31), `test/widget/progress_persistence_test.dart` (12),
  `integration_test/progress_restart_1_test.dart` + `_2_test.dart` (real
  app-process restart on the iOS simulator; logs in `docs/stage1_evidence/`).
- Rows changed: #4, #20 → COMPLETE, #21 → COMPLETE, #30 → PARTIAL, #34 → PARTIAL.
- Not done in Stage 1 (by plan): round checkpoints (Stage 2), attempts and
  reading evidence writing (Stage 3), observer and cold read (Stage 4),
  content packs (Stage 5), device/offline QA and goldens (Stage 6).
- Physical-device offline verification: **pending** (OFF-01).

### Stage 2 — 2026-12-13: round-level checkpoints and real restore
- PDF: p6, p11 (G02 loop and acceptance), p15, p23 (§8.1–8.2), p26 (§9.3 Checkpoint), p29 (SAVE-01, RUN-01), p34.
- Design and per-game details: `docs/persistence_design.md` § Stage 2.
- Games (approved order): 9 sound trail, 8 letter bridge, 7 magic painting, 4 سَ balloons, 6 مَ factory, 2 Thaloub Run. Intros 1, 3, 5 restart from the beginning.
- Store: `saveCheckpoint` / `loadCheckpoint` / `clearCheckpoint` (child-scoped, one per child/adventure/step/engine, JSON validated, cleared on completion and reset).
- Tests: per-game `test/unit/*_checkpoint_test.dart`, `test/unit/progress_store_test.dart` (checkpoint cases), `test/widget/step_resume_test.dart`; device: `integration_test/step{9,8,7,4,6,2}_resume_{1,2}_test.dart` — all passing; logs in `docs/stage2_evidence/`.
- Rows changed: #10 → COMPLETE, #34 → COMPLETE (iOS simulator; physical devices pending, Stage 6).
- Not done (by plan): attempt log / reading evidence (Stage 3), observer & cold read (Stage 4), content packs (Stage 5), device/offline QA & goldens (Stage 6). The PDF's `checkpoint_save` analytics event (p28) is Stage 3.

### Stage 3 — 2026-12-13: attempt log, learning events, reading-evidence store
- PDF mapping: `docs/stage3_attempts_and_evidence.md`. Schema note: `docs/persistence_design.md` (Stage 3).
- Code (already begun by Claude Code, finished and tested here): `SessionRecorder`, schema v2 (`events.step_id/engine_id/progress_epoch`), attempts and events written from the six round games. Intros (steps 1, 3, 5) open a session but are not given the sink, so they record no attempts.
- Reading evidence: `recordReadingEvidence` only. Games cannot write it. A correct trail reading is asserted to leave `reading_evidence` empty.
- Out of this stage, on purpose: observer UI, cold-read probes, mastery / 48 h retention, hint timing (still 7–8 s).
- VOCAB-01 stays open and unimplemented: `docs/issues/VOCAB-01_letters_only_correction.md`.
- Tests: `test/unit/session_recorder_test.dart` (7), `test/unit/progress_store_test.dart` (v1→v2 migration included), `test/widget/stage3_event_sink_test.dart` (six screens).
- Full suite on 2026-12-13, excluding `test/tmp_screenshot_test.dart`: **343 passed, 6 skipped, 0 failed**.
- `test/tmp_screenshot_test.dart` still does not finish. "shot 1024 debug" writes `docs/screenshots/home_layout_1024x768_debug.png` and then stays open. It calls `RenderObject.toImage` / `toByteData` directly in the widget test, not inside `tester.runAsync`. Killed after 25s; the second test was not reached. This is the pre-existing screenshot hang, not a Stage 3 failure.
- Rows changed: #8 → COMPLETE, #16 → PARTIAL, #30 → COMPLETE, #33 → COMPLETE, #35 → COMPLETE, #36 → PARTIAL.
- SAVE-01 caveats unchanged from Stage 2: iOS simulator only; opening stories have no checkpoint; a gesture in progress is not saved; Step 2's first device check used a direct dock call and a later real tap was run (see Stage 2 evidence).

### Stage 4 — 2026-12-13: adult observer and baseline cold read
- Mapping: `docs/stage4_observer_and_cold_read.md`.
- Placement follows the client: before step 1, off the path, behind the adult sum gate. The PDF's slot after Game 4 was not used.
- Item shown: «رَسَمَ» only (PDF FTH-01). No audio, no meaning picture, no hint, no training attempt.
- Transfer-word bank (PDF p28 §11.3) is not implemented. No word list was approved.
- 48-hour retention probe is not this stage.
- VOCAB-01 was not implemented.
- Rows changed: #17 → COMPLETE, #18 → PARTIAL, #36 → COMPLETE. #16 stays PARTIAL.
- Still open from earlier stages: physical-device SAVE-01, opening-story checkpoints, full engine event-name traces, hint timing 7–8 s vs 4–6 s, `test/tmp_screenshot_test.dart` hang.

### Stage 5 — 2026-12-13: reusable engines and content packs
- Mapping: `docs/stage5_engines_and_packs.md`.
- The four PDF engines are ENG-G01 Pop & Catch, ENG-G02 Thaloob Run, ENG-G05 Al-Wasl Magic, ENG-G06 Sound Trail / Blend (p5, p9–13). G03 and G04 stay deferred (p12).
- Shipped pack `fatha_2.0.0` is what the nine steps play. Fixture pack `fixture_2.0.0` uses the same engine classes with different letters, skin ids and balloon counts.
- Not this stage: VOCAB-01, the PDF cold read after Game 4, the transfer-word bank, the 48-hour probe, hint timing, opening-story checkpoints, physical-device QA, the screenshot-test hang. None of those is a prerequisite for the pack loader.
- Rows changed: #29 → PARTIAL, #31 → COMPLETE, #32 → COMPLETE. #6 stays PARTIAL.
- Targeted tests: `test/unit/content_pack_test.dart` plus the paint, join, trail, run, cold-read and session-recorder tests: 105 passed.
- Full suite on 2026-12-13, excluding `test/tmp_screenshot_test.dart`: **357 passed, 6 skipped, 0 failed**. The screenshot hang was not re-run.



### Stage 6 — 2026-12-13/14: VOCAB-01, data-driven letters, mastery and retention, QA
- Full per-requirement statuses (all 53 IDs kept): `docs/stage6_compliance_audit.md`.
  Updated totals: **31 COMPLETE, 2 COMPLETE (iOS simulator), 15 PARTIAL,
  3 UNVERIFIED, 1 NOT IMPLEMENTED, 1 DEVIATION**. These supersede the §3
  statuses and §4 totals above, which are kept as the Stage 5 record.
- VOCAB-01 and the FTH-01 vocabulary policy: `docs/stage6_vocabulary_audit.md`
  (step 4 سمكة round and step 6 banana hall removed with checkpoint v2 +
  v1 migration; step 1 example scene skipped; Home word-free; step 9 wrong
  cards never pronounced; tests in `fth01_vocabulary_policy_test`).
- Content pack format 2 (`fatha_2.1.0`, `fixture_2.1.0`), letters table,
  skins, 265-asset manifest, transfer-word slot: `docs/engine_architecture.md`.
- Mastery (schema v3) and the 48-hour review: `lib/domain/mastery/mastery.dart`,
  `lib/features/observer/retention_review_screen.dart`.
- Hints 5 s (#39), Arabic goldens (#13), music ducking and preload (#23,
  #24), event order (#36), cold read refused once the path was seen (#18).
- Remaining: `docs/stage6_remaining_work.md`; devices:
  `docs/stage6_device_test_plan.md`; audio: `docs/audio_asset_status.md`;
  build: `docs/build_and_release.md`.

### Stage 6 closing phase — 2026-12-14
- Step 9 «read alone» (independent pass, no sound/hint/picture) before the
  meaning picture, with adult 0/1/2 scoring behind the gate
  (`FTH-01-post-game4`): #15, #16, #18, #19 → COMPLETE.
- Intros: first visit in full; completed intros replay with a skip (#49 →
  PARTIAL, length needs device timing). Two-tap in-game exit (#5 →
  COMPLETE). Home buttons ≥ 48 dp tested at phone and tablet sizes (#45).
  Timing markers measured and used by step 9's blend (#27 stays PARTIAL).
- Totals now: **36 COMPLETE, 2 COMPLETE (simulator), 11 PARTIAL,
  3 UNVERIFIED, 0 NOT IMPLEMENTED, 1 DEVIATION** — details in
  `docs/stage6_compliance_audit.md`.

### Client observations — 2026-12-14
- All nine steps manually validated by the developer; simulator gameplay
  sessions are not repeated.
- Step 4 shows سَ only (رَ tokens removed); step 9 letters spaced (tatweel
  join, thin space after ر) and letter sounds sequential, never overlapping;
  step 3 water sounds; سَ in games 7–8 investigated (no technical defect —
  human listening decision H-6); backgrounds: `docs/background_visual_proposal.md`.
