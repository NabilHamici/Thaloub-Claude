# VOCAB-01 — Letters-only correction (vocabulary examples)

Status: **OPEN — documented, not implemented** (to be done as its own task,
separately from Stage 3). Audit date: 2026-12-13. Code state: `main` at
`6c67631` + working tree.

## Decisions this issue implements
Approved by the client (Dec 2026):
1. Step 1: remove the unwanted «رَسَمَ» example and its Home transition.
2. Step 4: remove the «سَمَكَة» vocabulary round.
3. Step 6: remove the banana stage and the fruit distractors.
4. Keep the approved letter demonstrations, the letter sounds and the final
   Step 9 «رَسَمَ» reading activity.

Already done earlier (Dec 2026, behind `kTeachExampleWords = false` in
`lib/engines/common/content_policy.dart`): Step 3 «سمكة» card + line and
Step 5 banana + «مَوْزَة» line no longer play. Their code and recordings are
still in the project (dormant).

PDF context: p3 (no word without approved Fusha, full diacritics and an
age-appropriate meaning; no distractor before it is introduced); p7 and p14
(Home shows no new target word; «رَسَمَ» is not shown in the Hero and not
pronounced before it is measured); p27 §10.2 (the letter intro: Thaloub →
letter + fatha → 2–3 clear repetitions → «دَوْرُك الآن» — no example word).

## Occurrences

Legend — **V** = violates an approved decision; **R** = related, needs a
client decision; **K** = keep (approved); **D** = dormant (disabled, still
present).

### Step 1 — رَ intro (`lib/engines/clip/`, `GamePlay1`)
| # | Location | Context | Status | Required correction |
|---|---|---|---|---|
| 1 | `ra_clip_game.dart` 556–575 (`IntroPhase.scene3Enter/Voice/Hold`) | Scene 3 plays `IntroAudio.justLikeRacama` («… مِثْلَ رَسَمَ») while Thaloub points at the word board | **V** (decision 1) | Skip scene 3 (go from the third «رَ» to the child's turn, as done for Steps 3 and 5); keep the three «رَ» repetitions |
| 2 | `clip_scene_paint.dart` 822–878 (`exampleBoardAt`, "RTL رَسَمَ"), 1098 ("Approved example word") | The «رَسَمَ» word board drawn in scene 3 | **V** | Not drawn once scene 3 is skipped; comment to be corrected |
| 3 | `core/audio/audio_manager.dart` 33, 40 (`justLikeRacama`, duration) | Path/duration of `assets/GamePlay1/JustLikeRacama.m4a` | **V** (unused after #1) | Leave the asset (not deleted); constant unused or behind the content switch |
| 4 | `ra_clip_game.dart` 956–958 (`ClipEvKind.word/wordBurst` → `PackAudio.wordRasama`), `clip_constants.dart` 83 (`ClipEv(9.5, wordBurst)`) | Legacy HTML timeline (`_updateLegacy`), only when the director is not live; `start()` sets `directorLive = true` | **R/D** (legacy path; plays «رَسَمَ» if ever used) | Confirm unused; remove the word event from the legacy timeline or gate it |
| 5 | `features/home/home_screen.dart` 186 (`label: HomeStrings.wordRasama`) | The iris transition from Home to the path shows «رَسَمَ» | **V** (decision 1: "its Home transition") | Use a neutral label (e.g. the adventure name without the word, or none) |
| 6 | `home_screen.dart` 491 (`AdventureCard(word: HomeStrings.wordRasama …)`) | Home's open adventure card shows «رَسَمَ» | **R** (PDF p7/p14: Home must not reveal the new target word) | Client decision: card without the word (art only / "المغامرة ١") |
| 7 | `home_screen.dart` 501–507, `home_strings.dart` 8–10 | Locked cards «مَسَكَ», «دَفَعَ», «وَقَفَ» (future adventures FTH-02…) | **R** (shows future words; PDF p5 allows locked "قريبًا" cards) | Client decision |
| 8 | `features/mission/mission_placeholder_screen.dart` 11 | Default `word = HomeStrings.wordRasama` (placeholder screen) | **R** (check whether reachable) | Confirm unreachable or neutral |

### Step 3 — سَ intro (`lib/engines/seen_clip/`, `GamePlay2`)
| # | Location | Context | Status | Required correction |
|---|---|---|---|---|
| 9 | `seen_clip_game.dart` `SeenPhase.fish` (gated by `kTeachExampleWords`) | Old «سمكة» card + `JustLikeSamaka` line — no longer plays; the fish still leaps (story), Thaloub points at the letter | **D** | Decide: keep behind the switch or delete the dormant branch |
| 10 | `seen_stage_paint.dart` 526 (`word` card «سمكة») | Painter for the dormant card | **D** | As #9 |
| 11 | `audio_manager.dart` 53, 68 (`justLikeSamaka`) and `assets/GamePlay2/JustLikeSamaka.m4a` | Dormant recording | **D** | As #9 (asset kept, unused) |
| 12 | `features/sa_clip/sa_clip_screen.dart` 9 | Doc comment lists `JustLikeSamaka` in the audio order | **D** (stale comment) | Update the comment |

### Step 4 — سَ balloons (`lib/engines/sa_balloons/`, `GamePlay3`)
| # | Location | Context | Status | Required correction |
|---|---|---|---|---|
| 13 | `sa_balloon_game.dart` 112–115 `rounds = [(seen, 3), (samaka, 1)]` | The second round (the «سَمَكَة» card hidden under balloons) | **V** (decision 2) | One round (`seen ×3`), then "say it" and the finale; no flight to a second roof |
| 14 | `sa_balloon_game.dart` (`TargetKind.samaka` branches: catch line, hint, intro line, say-it) | `catchSamaka`, `hintSamaka`, `wordIntro`, `popForSamaka`, `sayItSamaka`, `round2Complete` | **V** | Removed with #13 |
| 15 | `sa_balloons.dart` 84 (`enum TargetKind { seen, samaka }`), 355–396 (`samakaCard` painter) | The fish word card art | **V** | Removed or unused |
| 16 | `sa_balloon_voice.dart` 41–56 and `assets/GamePlay3/SaBalloon12…17_*Samaka.m4a` (5 files) | Voice lines for the word round | **V** | Lines unused; assets kept (not deleted) unless the client asks |
| 17 | Step 4 checkpoint (Stage 2): `snapshot`/`_SaResume` assume 2 rounds; next = 2 is the finale | Format depends on the round count | **V (follow-on)** | Bump `checkpointVersion` to 2; v1 checkpoints with `next ≥ 1` map to the finale / say-it — or are refused (start fresh) |

### Step 5 — مَ intro (`lib/engines/ma_intro/`, `GamePlay4`)
| # | Location | Context | Status | Required correction |
|---|---|---|---|---|
| 18 | `ma_intro_game.dart` `MaIntroPhase.banana`, `bananaT`, `bananaHeld`, banana drawing (603–607), `fox_acts.dart` `_maBanana` | Dormant banana flight («مَوْزَة») | **D** | Decide: keep behind the switch or delete |
| 19 | `ma_common/ma_voice.dart` `MaIntroVoice.mawza` and `assets/GamePlay4/MaIntro07_Mawza.m4a` | Dormant line | **D** | As #18 |
| 20 | `MaIntro08_SayIt.m4a` ("repeat after me") | Content not confirmed (it may ask to repeat «مَوْزَة») | **R** | Listen; if it names the word, replace/re-record |

### Step 6 — مَ factory (`lib/engines/ma_factory/`, `GamePlay4`)
| # | Location | Context | Status | Required correction |
|---|---|---|---|---|
| 21 | `ma_factory_game.dart` 87–90 `stages = [(maCube, [raCube, saCube]), (banana, [apple, carrot, cupcake])]` | Second hall: catch bananas among fruit | **V** (decision 3) | One hall (مَ cubes vs رَ/سَ cubes), then "say it" and the finale; no gate to a second hall |
| 22 | `ma_factory_game.dart` `MaItemKind.banana/apple/carrot/cupcake`, 849–858 drawing, `isTarget` includes banana | Fruit items | **V** | Removed |
| 23 | `ma_common/ma_art.dart` (banana, apple, carrot, cupcake painters), `ma_common/ma_sfx.dart` and `ma_factory_sound.dart` (`catchBanana`, wrong fruit sounds), `ma_factory_world.dart` (banana hall decor) | Art and sound of the fruit stage | **V** | Unused/removed |
| 24 | `ma_voice.dart` `MaFactoryVoice.findBananas, catchBanana1–3, wrongFruit, hintBanana, toNextRoom` and `assets/GamePlay4/MaFactory11…16` (6 files) | Voice lines | **V** | Unused; assets kept unless the client asks |
| 25 | Step 6 checkpoint (Stage 2): 2 halls; next = 1 is the banana hall | Format depends on the hall count | **V (follow-on)** | Bump `checkpointVersion` to 2; v1 checkpoints at hall 2 → "say it"/finale, or refused |

### Step 8 — letter bridge
| # | Location | Context | Status | Required correction |
|---|---|---|---|---|
| 26 | `JoinGame.rounds[4]` (رَ سَ مَ) + `Join13_Word`, `Join19_Rasama` | Builds and says «رَسَمَ» in the last round | **K** — the PDF's Al-Wasl activity builds رَسَمَ (p13, p14) | None (but see PDF p14: the word is then heard before any cold read — Stage 4 note) |

### Step 9 — sound trail
| # | Location | Context | Status | Required correction |
|---|---|---|---|---|
| 27 | `TrailGame.rasama`, `Trail05_Word` | The approved reading of «رَسَمَ» | **K** (decision 4) | None |
| 28 | `TrailGame.cardWords` «سَمَرَ», «مَرَسَ» | Distractor words in the find round | **R** — not covered by the decisions; PDF p3 requires every word to be approved (Fusha, diacritics, meaning) | Client / specialist approval, or replace with non-word groupings agreed by the specialist |

### Path, docs, fonts (not child-facing teaching)
| # | Location | Context | Status | Required correction |
|---|---|---|---|---|
| 29 | `path_strings.dart` (`wordRasama`, `boardTitle`, `footTrail`), path header (`adventure_path_screen.dart` 405), path cards' iris words for steps 8–9 | The adventure name on the path, after entering | **K** — PDF p5 shows the رَسَمَ card on the path | None |
| 30 | `app_fonts.dart` 88–104, `font_test_screen.dart`, `design_system_showcase.dart` | Font QA / design showcase strings | **K** (developer screens, not reachable by children) | None |
| 31 | `docs/m3a*_*.md`, `docs/step*_voice_script.md` | Historical design notes and scripts listing the word lines | — | Mark as superseded when VOCAB-01 is implemented |

### Tests that encode the current content (must change with the correction)
| # | File | What it asserts |
|---|---|---|
| 32 | `test/unit/intro_scene_sequence_test.dart`, `intro_scene4_sequence_test.dart` | Step 1 scene 3 with `JustLikeRacama` |
| 33 | `test/unit/sa_balloon_game_test.dart`, `sa_balloon_story_frames_test.dart`, `sa_balloon_checkpoint_test.dart`, `test/widget/step_resume_test.dart` (step 4 case), `integration_test/step4_resume_*` | Two rounds incl. the samaka round; checkpoints at roof 2 |
| 34 | `test/unit/ma_factory_game_test.dart`, `ma_factory_story_test.dart`, `ma_sfx_test.dart` (factory part), `ma_voice_integration_test.dart`, `ma_factory_checkpoint_test.dart`, `step_resume_test.dart` (step 6 case), `integration_test/step6_resume_*` | Banana hall, fruit sounds and lines; checkpoints in hall 2 |
| 35 | `test/unit/seen_clip_audio_test.dart`, `seen_intro_story_frames_test.dart`, `ma_intro_story_test.dart`, `ma_voice_integration_test.dart` (intro part) | Already updated to letters-only for Steps 3 and 5 |

## Acceptance for VOCAB-01 (when implemented)
- No example vocabulary is shown or said in Steps 1, 3, 4, 5, 6; letter
  demonstrations and sounds unchanged; Step 9 «رَسَمَ» unchanged.
- Home transition (and, if decided, the Home card) shows no «رَسَمَ».
- Steps 4 and 6 checkpoints migrated (version 2) with tests; old saved
  checkpoints handled safely.
- All affected tests updated; simulator recordings of Steps 1, 4, 6.
- Open decisions answered: #6, #7, #20, #28 and the dormant code (#9–11,
  #18–19: keep behind the switch or delete).
