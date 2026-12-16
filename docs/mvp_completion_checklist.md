# Osratouna Al-Fatha — MVP completion checklist (definitive)

Date: 2026-12-14. Authority: `docs/Osratouna_Fatha_Bible_v2.pdf` (35 pages,
read in full for this checklist; page numbers below are the PDF's). Secondary
evidence: `docs/stage6_compliance_audit.md` (53-row matrix),
`docs/stage6_remaining_work.md`, `docs/observation_progress_audit.md`,
`docs/character_foley_audit.md`. Code: uncommitted working tree on `main`.

Status: **Complete** = implemented and evidenced here · **Partial** · **Missing**
· **Deferred** (PDF says not in MVP) · **Device** = implemented, acceptance
needs physical hardware · **Decision** = needs the owner's approval.

Manual validation: the owner played and validated all nine steps personally
(2026-12-14). Gameplay is not re-run here; evidence is code + automated tests.

## 1. What the PDF makes mandatory (§2.1 Must Build, §2.4 DoD, §12 QA, p15)

| # | Requirement (PDF) | Status | Evidence | Remaining action | Priority |
|---|---|---|---|---|---|
| 1 | Flutter app shell; mini Home with one CTA «هَيّا نُكمِل» + entry to the Fatha path (p5, p7, p14) | Complete | `lib/features/home/home_screen.dart`; `test/widget/home_screen_test.dart` | — | — |
| 2 | Home does not reveal the new target word (p7, p14) | Complete | `kHomeShowsAdventureWords=false`; رَسَمَ drawing art hidden until step 9; tests in `home_screen_test.dart` | — | — |
| 3 | Fatha path RTL, current card on the right, ≤ 4 visible cards, رَسَمَ open, rest locked "coming soon" (p5, p7) | Decision | Home shows 4 adventure cards (رَسَمَ open, 3 locked); the path shows the 9 steps of رَسَمَ (client journey, P-6) | Confirm this reading of p5/p7 (4 adventure cards on Home + 9-step path) | Low |
| 4 | Immersive session: no bottom navigation, exit not pressed by accident (p5) | Complete | Two-tap in-game exit (`exit_guard_test`, `join_touch_test`, `trail_touch_test`) | Ring drawn in 6 of 9 games (T-11, cosmetic) | Low |
| 5 | Four MVP engines G01 Pop & Catch, G02 Thaloob Run, G05 Al-Wasl, G06 Sound Trail, production quality (p5, p9–13) | Complete (logic) / Device (PERF-01) | Engine registry + 4 engines; steps 4,6,7 (G01), 2 (G02), 8 (G05), 9 (G06); owner manual validation | PERF-01 on device matrix | High |
| 6 | G03 Search & Discover, G04 Drag & Build | Deferred | PDF p5 §2.2, p12, p34 | Not built (correct) | — |
| 7 | Observer Mode hidden for the adult, no ASR (p5, p13, p28; OBS-01) | Complete | Adult gate; baseline + post-Game-4 + 48-h review; 0/1/2 + duration + note (`cold_read_screen_test`, `trail_independent_read_test`, `retention_review_screen_test`) | — | — |
| 8 | Simple reward: stars / one celebration + progress save; no re-grant on replay (p5; REWARD-01) | Complete | UNIQUE reward rows; one `reward_granted` per step (progress tests, `event_order_playthrough_test`) | — | — |
| 9 | One Audio Manager, no speech overlap, works offline (p5, p27; AUDIO-01) | Complete (host) | `AudioManager` / voice directors; max 1 voice in flight in tests; all audio bundled | Rapid-tap check on a device | Low |
| 10 | ContentPack JSON versioned + AssetManifest + local store + attempt log + checkpoint (p5, p24–26) | Complete | `assets/content/*`, SQLite v3 + migrations, `content_pack_test`, `progress_store_test` | — | — |
| 11 | FTH-01 complete with real or approved temporary assets (p5, p15) | Partial | All 9 steps playable; open listening items H-1…H-6 below; meaning-payoff art direction P-11 | Owner listening decisions (§3) | High |
| 12 | Second fixture pack proves data-driven reuse, no engine code change (p5, p26; DATA-01) | Complete | `fixture_2.1.0` (`content_pack_test`) | — | — |
| 13 | Airplane Mode from a clean install (p6; OFF-01) | Device | No network code in `lib/`; every asset bundled | Run on hardware (`docs/stage6_device_test_plan.md` test 1) | Critical |
| 14 | Force-close resumes the correct checkpoint in every engine (p6; SAVE-01) | Complete (simulator) | 12/12 two-process simulator runs (steps 2,4,6,7,8,9); unit/widget tests | Hardware run; opening-story checkpoints restart the story (T-3) | High |
| 15 | first attempt / hint / duration saved locally (p6; EVENT-01) | Complete | `session_recorder_test`, `progress_store_test` | — | — |
| 16 | No audio overlap, double tap never creates a double attempt (p6; TAP-01) | Complete | 300 ms guard (`session_recorder_test`) | — | — |
| 17 | رَسَمَ shaped correctly: isolated tiles, then connected (p6, p13; WASL-01) | Complete | `join_game_test`, `arabic_joining.dart` | — | — |
| 18 | Arabic golden cases رَسَمَ، مَسَكَ، دَفَعَ، وَقَفَ، أَكَلَ، يَ on target devices (p22, p29; AR-01) | Complete (host) / Device | `test/golden/arabic_shaping_golden_test.dart` | Check on target devices | High |
| 19 | Logical RTL drag order never mirrored (p22; RTL-01) | Complete | step 8/9 tests, golden RTL check | — | — |
| 20 | Runner: auto-run, tap to jump, wrong = short bounce, no game over, no impossible jumps (p11, p14; RUN-01) | Complete | `ra_run_level_test`, `runner_jump_reach_test`, checkpoint test | — | — |
| 21 | Independent pass without sound; tracing ≠ reading evidence (p13, p14) | Complete | Step 9 «read alone» phase (`trail_game_test`) | P-4 confirm round 3 still sounds letters | Low |
| 22 | Cold read with no word audio and no meaning image (p7, p27; PROBE-01) | Complete | `cold_read_screen_test`, `trail_independent_read_test` | Baseline optional — P-2 | Medium |
| 23 | Meaning payoff only after measurement; Thaloub draws (p7, p15, p27) | Complete | Round 5 painting follows the reading; Thaloub `paintDab` on the canvas (`trail_game.dart`) — closes T-6 "draw" state | — | — |
| 24 | Minimum events session_start … session_end (p28 §11.1) | Complete | `event_order_playthrough_test` (13 events, order) | — | — |
| 25 | Observer score 0/1/2 + assistance + duration (p28 §11.2) | Complete | as #7 | — | — |
| 26 | Transfer probe: reserved real-word bank by a specialist; 48-h re-test (p28 §11.3) | Partial | 48-h review built; transfer-word slot validated in the pack | S-1 word bank (specialist content, not code) | High |
| 27 | Per-child records, isolation, learning export (p24–25, p32 Cohort 0 logs) | Complete | Multi-child store; `ChildLearningResultsScreen` + `LearningExport` JSON (`learning_export_test`, `learning_results_screen_test`) | — | — |
| 28 | Human Fusha voice, no TTS; separate files per phoneme / word / instruction / hint / success / retry / SFX / music (p15, p27) | Complete | Manifest types; no TTS anywhere | Listening items §3 | — |
| 29 | Music ducks under speech; SFX shorter and quieter than speech (p27) | Complete | `music_ducking_test`; per-game mixers; foley silent under voice (`thaloub_foley_test`) | — | — |
| 30 | Preload before sound-sensitive interaction; failure retries, never freezes (p27) | Complete | `audio_preload_test`, voice fallbacks | — | — |
| 31 | Timing markers independent of animation delays (p27) | Partial | Onset/offset measured for every speech file; step 9 uses them | Other story beats still use fixed delays (T-2) | Low |
| 32 | Hint after 2 errors or 4–6 s idle; never in a probe (p8, p10) | Complete | 5 s hints in steps 4,6,7,8,9; probes hint-free | — | — |
| 33 | No letter as distractor before it is introduced (p3, p22) | Complete | Pack validator `introduced` lists | S-3 step 9 decoy words | Low |
| 34 | Arabic from logical Unicode with a tested font; no rasterised words (p15, p22) | Complete (host) / Device | Validator; golden tests | Device check | Medium |
| 35 | Touch targets ≥ 48 dp on phone + tablet landscape (p27; UI-01) | Complete (host) / Device | `touch_targets_test`, layout tests | Devices | Medium |
| 36 | Thaloub never covers the letter in the teaching moment (p27) | Partial | Tested in steps 8–9 | Device check steps 1–7 | Low |
| 37 | Letter intro template, first time only, skippable replay, 15–22 s (p8, p27) | Partial | First visit full, replay skippable (`intro_first_time_test`) | Step 1 ≈ 24 s host estimate; time on device | Low |
| 38 | Session 6–9 min; rhythm change every 20–60 s (p3, p7) | Device | Real-time timers | Cohort/device timing | Low |
| 39 | Thaloub states idle, enter, run, jump, stumble/bounce, celebrate, draw (p15) | Complete | Fox actor performances incl. `scene1Entrance` (trip), `celebrate`, `paintDab` | — | — |
| 40 | SFX (p15 MVP assets) — character foley and UI feedback | Complete (pending owner decision U-1) | `ThaloubFoley` in all 9 steps (`thaloub_foley_test`); UI cues now audible (were silent placeholders, see U-1) | Owner listening pass | Medium |
| 41 | No impersonation of Lingokids assets; Thaloub IP unchanged (p5) | Complete | Original art/audio; Thaloub rig unchanged | — | — |
| 42 | Profile/release performance on the device matrix (p29; PERF-01) | Device | Simulator debug only | Device matrix | Critical |
| 43 | Deliverables: installable build + instructions, repo with commits, docs, asset list + ownership/licence notes, QA report per acceptance ID, known issues (p6, p31) | Partial | Docs, manifest, ownership notes, QA report (`stage6_compliance_audit.md` §3), known issues | Build/signing (T-4, T-10) and commits (T-5) need your authorisation | High |

## 2. Audio ownership

All audio in the project belongs to the owner (confirmed 2026-12-14),
including `GamePlay1/FootSteps.mp3`, `GamePlay1/BackGroundMusic.m4a`, the
balloon pop and every `thaloub_sfx` file. Licensing is **not** an MVP
blocker. The asset manifest records audio as `owned`; only the recordings with
an open educational question stay `pending_review` (§3). Art and fonts keep
`pending_review` (approval not recorded).

## 3. Needs your approval (not decided by the developer)

| ID | Item |
|---|---|
| H-1 | `GamePlay4/MaIntro08_SayIt.m4a` — confirm it does not say «مَوْزَة». |
| H-2 | `GamePlay4/MaFactory18_Goodbye.m4a` — same check. |
| H-3 | Step 7 line «نَرْسُمُ عَلَيْها بِالأَصْوات» (`GamePlay5/Paint03_Explain.m4a`) uses the target word's root before measurement (D-VOCAB-06): keep, or supply a re-recording. |
| H-4 | `MaFactory06_CatchCube_3.m4a` was never delivered (silent slot). |
| H-6 | سَ in steps 7–8 "sounds wrong": choose re-record or another existing سَ take (no technical defect found). |
| U-1 | The four UI cues (`UiSfx` pop / go / nope / giggle) played files that were **silent** (−91 dB). They now play existing project sounds at 55 % volume (`paint_select_pop`, `join_whoosh`, `ma_wrong_cube`, `fox_sparkle`). Approve, or revert to silence. |
| V-1 | A Thaloub giggle / short non-verbal reactions: no recording exists; `uiGiggle` uses a sparkle stand-in. Record one if wanted. |
| V-2 | The path screen's one-time narration `AdventureScreen/Adventure.m4a` (speech) — content not verified against the no-word rule. |
| S-1 | Reserved transfer-word bank (specialist). |
| S-2 / S-4 | Mastery operating rules; 0/1/2 scale for single letters. |
| S-3 | Step 9 decoy words «سَمَرَ», «مَرَسَ». |
| P-2 | Make the baseline cold read mandatory before the path? |
| P-3/#3 | Confirm Home (4 adventure cards) + 9-step path as the reading of PDF p5/p7. |
| P-4, P-9, P-11 | Read-alone details; observer corner; gameplay background art. |
| T-4/T-5/T-10 | Authorise a signed build and commits. |

## 4. Physical-device checks still required

OFF-01 (Airplane Mode clean install), SAVE-01 on hardware, AR-01 / Arabic
font on target devices, UI-01 tablet + phone, PERF-01 profile/release on the
agreed matrix, intro and session timing. Plan: `docs/stage6_device_test_plan.md`.
None can be closed on the host.

### Owner physical-device confirmation (2026-12-15)

The owner tested and confirmed every scenario listed above on a real iPhone and a real iPad, including
OFF-01 (Airplane Mode clean install), PERF-01 (release build), SAVE-01, AR-01, UI-01 and Step 7 resume.
Details: `docs/final_mvp_evidence_matrix.md` → “Owner confirmation on physical devices”. Open product decisions
(§3, e.g. P-2, S-1) and the release-build/commit authorisation (T-4, T-5, T-10) are unchanged.

## 5. Verdict

Every mandatory **code** requirement of the PDF is implemented. The MVP is
**not yet declarable complete** under the PDF's own Definition of Done (p6,
p29, p31): it still needs the device acceptance runs (OFF-01, PERF-01,
SAVE-01/AR-01/UI-01 on hardware), the owner's listening decisions (§3), the
specialist transfer-word bank, and an installable build with commit history
(which require your authorisation).

## 6. Verification run (2026-12-14)

- Full suite: `flutter test -j 2 --timeout 4x` → **455 passed, 6 skipped, 0 failed** (27 min 45 s).
  The 6 skips are the pre-existing Home golden tests (`skip: true`). A first
  run at default concurrency hit 50 per-test timeouts (no assertion failures)
  while another `flutter run` app occupied a CPU core; that is the "hang"
  seen earlier around `adventure_audio_session_test` (that file alone passes,
  10/10, in 1 min 51 s).
- Focused: content pack / manifest (CONTENT-01 + ownership), Thaloub foley,
  runner audio, preload, ducking, adventure audio session, Home, launch,
  path: 50/50 passed.
- `flutter analyze lib test`: 0 errors, 1 pre-existing warning
  (`thaloob_stage.dart` unused `safeRight`), style infos only.
