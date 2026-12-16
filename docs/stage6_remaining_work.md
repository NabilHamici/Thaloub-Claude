# Stage 6 — remaining work, known issues and handover checklist

> **Superseded for status (2026-12-14):** the definitive, PDF-traced list is `docs/mvp_completion_checklist.md`. All project audio is owner-owned (licensing is not a blocker); H-5 is closed by the manifest's `owned` status.


For the client and the next developer. Stage 6 end and closing phase, 2026-12-14. Only
genuine outstanding work is listed. Requirement numbers refer to the
53-row matrix in `docs/stage6_compliance_audit.md`.

## 1. Specialist approval (Arabic / pedagogy)

| ID | What is needed | Affects |
|---|---|---|
| S-1 | A **reserved transfer-word bank** (PDF p28 §11.3): real words from the mastered letters/vowels only, never shown or heard in the session, each with approver and date. Add to `tool/content_src/fatha.json` → `transferWords`, regenerate. No code change: the pack validates it and the 48-h review shows the slot. | #16, #18, #37 |
| S-2 | Confirm or change the operational choices in `lib/domain/mastery/mastery.dart`: estimatedLevel = latest observer score; review due 48 h after step 9; "overdue" = more than 24 h past due; one-week review not scheduled. | #37 |
| S-3 | Step 9 round 4 distractor cards «سَمَرَ», «مَرَسَ» are real words; they are no longer pronounced (D-VOCAB-02) but still shown. Approve them or supply replacements. | #43, vocabulary policy |
| S-4 | Applying the 0/1/2 observer scale to single letter sounds in the 48-h review (the PDF defines it for word reading). | #37 |

## 2. Human listening / audio approval

| ID | Item |
|---|---|
| H-1 | `assets/GamePlay4/MaIntro08_SayIt.m4a` (step 5, `ma_intro_game.dart:492`): confirm it does not say «مَوْزَة». |
| H-2 | `assets/GamePlay4/MaFactory18_Goodbye.m4a` (step 6 finale, `ma_factory_game.dart:918` and `:372`): same. |
| H-3 | New specialist-approved recording to replace `Paint03_Explain.m4a` («… نَرْسُمُ عَلَيْها بِالأَصْوات!»); none exists (D-VOCAB-06). |
| H-4 | `MaFactory06_CatchCube_3.m4a` was never delivered (silent slot). |
| H-5 | Record approval status for the 261 `pending_review` assets in the manifest. |

| H-6 | **سَ in games 7 and 8 sounds wrong** (client, 2026-12-14). Investigation: steps 3, 7, 8 and 9 all play the same file `assets/GamePlay2/LetterSA.m4a` through the same voice channel (no pitch/rate change; mapping correct). Acoustics: ≈150 ms «س» + ≈360 ms vowel, the same shape as the other سَ the speaker says (`LetterSaSaysSA` final سَ ≈150 + 370 ms; `SaBalloon10` ≈150 + 400 ms); pitch 271 Hz vs 300–340 Hz for the step 7–8 narration. No technical defect found. A human must listen and choose: re-record سَ to match the step 7–9 narrator, or approve using another existing سَ take. Not changed (no recording edited or replaced). |

## 3. Physical-device testing

All of `docs/stage6_device_test_plan.md`: OFF-01 Airplane Mode clean
install, SAVE-01 on hardware, AR-01 on target devices, UI-01 tablet
landscape, PERF-01 in profile/release on Android economy + mid-range phones
and a tablet, intro and session timing. None has been run on hardware.

## 4. Product decisions (client)

| ID | Decision | State |
|---|---|---|
| P-1 | Home: the open «رَسَمَ» card shows its paper ground and letter bubbles (no drawing art) until step 9 is done. Approve the look. | open |
| P-2 | Should the baseline cold read become mandatory before the child can enter the path? (Optional, adult-started; refused once the path was seen.) **Not made mandatory** in the 2026-12-14 observation audit — needs your approval. | open |
| P-3 | Post-Game-4 cold read before the meaning picture | **built** (closing phase): step 9 «read alone» + adult scoring behind the gate |
| P-4 | Independent pass without sound | **built** as the «read alone» phase; step 9 round 3 ("alone") itself still sounds the letters while the child slides — confirm that is acceptable |
| P-5 | Step 2 stays رَ only (approved); conflict with PDF p14 documented (D-RUN-01). | decided |
| P-6 | Nine path cards are visible; PDF p5 says ≤ 4 (#4). | decided (nine-step journey) |
| P-7 | Intros first time only, skippable replay | **built**: completed intros replay from their card with a skip button |
| P-8 | Accidental-exit protection | **built**: two taps within 2 s on the in-game home button — confirm the interaction with children |
| P-10 | Step 4 shows سَ only (no رَ tokens) — decided 2026-12-14; PDF p10 distractors still present in steps 6 and 7. | decided |
| P-11 | Gameplay backgrounds: approve the direction in `docs/background_visual_proposal.md` and commission the artwork (none was created). | open |
| P-9 | New: how long the child must wait (3 s) before the «read alone» continue button appears; whether the adult scoring corner (long-press, top right) suits observers. | open |

## 5. Technical work still open

Adult learning results + clipboard JSON export for one child were added in
the 2026-12-14 observation audit (`ChildLearningResultsScreen`,
`LearningExport`). Parent dashboard remains out of MVP (PDF p5). See
`docs/observation_progress_audit.md`.

| ID | Work | Req |
|---|---|---|
| T-1 | ~~Intro first-time-only + skippable replay~~ — done | #49 |
| T-2 | Timing markers: measured for every speech file and used by step 9's blend; other story beats still use fixed `_later` delays. | #27 |
| T-3 | Opening-story checkpoints: a kill during a letter intro or a game's opening story restarts that story (the round checkpoints after it are kept). | #34 |
| T-4 | Release signing: Android release uses the debug key; iOS needs the client's team. | #53 |
| T-5 | Commit history: all work uncommitted on `main` (by instruction). | #53 |
| T-6 | Thaloub "draw" state not verified as a distinct state. | #51 |
| T-7 | Hand cues not re-audited for steps 1–7. | #38 |
| T-8 | Superseded `assets/content/*_2.0.0.json` bundled but never loaded (untracked files are not deleted). | — |
| T-9 | Steps 3, 5, 7–9 use real-time timers, so host tests cannot time them. | #49, #50 |
| T-10 | No release artifact built in Stage 6 (skipped at the client's request). | #53 |
| T-11 | The armed-exit ring is drawn in six games; steps 1, 2 and 3 use the same two-tap rule without the ring. | #5 |

## 6. Known issues / technical debt

- Analyzer: 0 errors, 1 pre-existing warning (`thaloob_stage.dart:151`
  unused variable), style infos.
- `card_rasama_art.svg` line 41: a comment holds a character strict XML
  parsers reject (flutter_svg renders it).
- The Arabic golden image is a macOS baseline (platform-specific).
- `flutter test` on a device uninstalls the app after a run; two-process
  resume checks need `--no-uninstall` on run 1.
- Dormant example-word code (Steps 3, 4, 5, 6, 1 legacy) is kept behind
  `kTeachExampleWords = false` and listed in `fth01_vocabulary_policy_test`.

## 7. Handover checklist

- [x] Nine-step journey intact; four engines; G03/G04 not built.
- [x] Content pack v2 + fixture + asset manifest with checksums.
- [x] SQLite schema v3 with migrations; multi-child; reset/delete.
- [x] Checkpoints with v1→v2 migration for steps 4 and 6.
- [x] Attempt log, events (13 PDF events, order tested), reading evidence separate.
- [x] Observer baseline cold read; step 9 independent reading + post-Game-4 adult score; 48-h review; mastery rows.
- [x] Intros: first time in full, completed intros replay with skip; two-tap exit in games; ≥ 48 dp home buttons.
- [x] Timing markers measured into the manifest and pack; step 9 blends with them.
- [x] Vocabulary policy enforced by tests.
- [x] Full test suite and analyzer run (see compliance audit).
- [ ] Specialist items S-1…S-4.
- [ ] Human listening H-1…H-5.
- [ ] Device matrix (`docs/stage6_device_test_plan.md`).
- [ ] Product decisions P-1…P-8.
- [ ] Release signing and commit history (T-4, T-5).
