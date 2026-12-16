# Stage 6 — FTH-01 vocabulary audit and nine-step ↔ PDF mapping

Date: 2026-12-13. Code state: `main` at `6c67631` + working tree (nothing
staged or committed). Spec: `docs/Osratouna_Fatha_Bible_v2.pdf`.

Rule applied (client clarification, Stage 6): the child meets only رَ، سَ، مَ
and the approved word «رَسَمَ» where the PDF places it. No example word
(مَوْزَة, سَمَكَة, رُمّانة, …) is shown, said, used as a round or distractor,
or restored from an old save. Instructional narration (e.g. «دَوْرُكَ الآن»,
«اُنْقُرِ البالونات») is not taught vocabulary and is allowed, except where
it gives away the target word (see D-VOCAB-06).

## 1. The nine steps, the PDF objectives and the four engines

PDF FTH-01 sequence (p14): Mission open → Game 1 Paint Bubbles (Pop & Catch)
→ Game 2 Crayon Run (Thaloob Run) → Game 3 Letter Bridge (Al-Wasl) → Game 4
Magic Line (Sound Trail) → Observer cold read → meaning payoff + reward.
Hidden sequence (p7): exposure → easy success → retrieval → application →
shaping/joining → guided blend → independent evidence → meaning → review.

| Step | Screen | PDF engine / item | PDF objective served | Letters it may use | Notes |
|---|---|---|---|---|---|
| 1 | رَ intro | Letter intro clip §10.2 (p27); not an engine | Exposure: Thaloub → letter + fatha → 3 × «رَ» → «دَوْرُكَ الآن» + silence | رَ | Scene 3 «… مِثْلَ رَسَمَ» removed (VOCAB-01) |
| 2 | Thaloub Run | **ENG-G02 Thaloob Run** (p11; PDF Game 2) | Retrieval inside movement; wrong = 0.5–1 s slow-down, no game over | رَ only | PDF wants ر/س/م on the path; see D-RUN-01 |
| 3 | سَ intro | Letter intro clip | Exposure | سَ | Fish leaps (story object), no «سَمَكَة» card or line |
| 4 | سَ balloons | **ENG-G01 Pop & Catch**, skin `lantern_rooftops` | Easy success → discrimination; distractors introduced-only (p3, p25) | سَ target, رَ decoys | One round (VOCAB-01); مَ not introduced yet |
| 5 | مَ intro | Letter intro clip | Exposure | مَ | No banana, no «مَوْزَة» |
| 6 | مَ factory | **ENG-G01 Pop & Catch**, skin `letter_factory` | Discrimination مَ vs رَ / سَ | مَ target, رَ / سَ decoys | One hall (VOCAB-01); say-it shows the letter |
| 7 | Magic painting | **ENG-G01 Pop & Catch**, skin `sound_paint` = PDF Game 1 "Paint Bubbles", activity FTH-01-A1 (p14, p25) | Application: hear a sound, pick its letter, 6 rounds, introduced-only | رَ سَ مَ | The PDF's DATA-01 swap target (p26) |
| 8 | Letter bridge | **ENG-G05 Al-Wasl Magic** (p13; PDF Game 3) | Shaping/joining: ر separate, س+م join; builds «رَسَمَ» (WASL-01) | رَ سَ مَ | Join rule now from Unicode joining types |
| 9 | Sound trail | **ENG-G06 Sound Trail / Blend** (p13; PDF Game 4) + meaning payoff | Guided blend → independent pass → meaning picture | رَ سَ مَ, word «رَسَمَ» | See D-VOCAB-02, #15 (silent pass), PROBE-01 |
| — | Observer cold read | PROBE-01 / OBS-01 (p14, p28) | Independent reading evidence | «رَسَمَ» as text | Built as a baseline before step 1 (Stage 4); the PDF slot after Game 4 is not built (D-PROBE-01) |

Engine use: all four MVP engines are used; G03/G04 are not built (deferred,
p12). Pop & Catch is used three times with three skins (p9: one engine,
skins from data).

### Differences between the nine-step journey and the PDF (kept, documented)
1. Order: the PDF plays all letter clips, then Game 1 (paint) before Game 2
   (run). The journey interleaves intros and games and plays the runner
   (step 2) before the سَ and مَ intros. Consequence: D-RUN-01.
2. Pop & Catch appears three times (steps 4, 6, 7); the PDF has it once.
   Same engine, different skins: allowed by p9.
3. No observer cold read between the reading (step 9 rounds 1–4) and the
   meaning payoff (step 9 round 5). The PDF puts the cold read there (p14).
4. Steps 1, 3, 5 are path steps; in the PDF they are clips.

## 2. Child-facing vocabulary: what was found and done

Every Arabic string literal in `lib/` (231 in code), every voice-line
transcript, every recording mapped to a game, every round in the shipped
pack, and the checkpoint migrations were inspected.

| Where | What | Child could meet it? | Action |
|---|---|---|---|
| Step 1 scene 3 | «… مِثْلَ رَسَمَ» + word board | Yes (before) | Removed: the third «رَ» slides to «دَوْرُكَ الآن» |
| Step 1 legacy timeline | «رُمّانة» card, «رَسَمَ» burst | No (`seek()` only, tests) | Also gated by `kTeachExampleWords` |
| Home → path transition | «رَسَمَ» iris label | Yes (before) | Removed |
| Home cards | «رَسَمَ», «مَسَكَ», «دَفَعَ», «وَقَفَ» | Yes (before) | Hidden (`kHomeShowsAdventureWords = false`); card, art, lock and «قَريبًا!» kept — D-VOCAB-04 |
| Step 3 | «سمكة» card, JustLikeSamaka | No (`kTeachExampleWords` off, earlier) | Test: `wordAt` never set |
| Step 4 | سمكة round, 6 lines, fish card | Yes (before) | Removed from the pack; validator refuses `samaka`; v1 saves migrate |
| Step 5 | Banana, «مَوْزَة» line | No (off, earlier) | Test: phase `banana` never reached |
| Step 6 | Banana hall, fruit decoys, 6 lines, «مَوْزَة» card at say-it | Yes (before) | Removed; say-it shows مَ with the approved «مَ» recording; v1 saves migrate |
| Step 9 round 4 | Cards «سَمَرَ», «مَرَسَ»; a wrong card blends itself aloud | **Yes (still)** | **D-VOCAB-02** — not changed without a decision |
| Path | «رَسَمَ» in the header, board title, step 8–9 cards and iris labels | Yes | Kept (PDF p5 shows it on the path) — D-VOCAB-05 |
| Path step footers | «… الأَرْنَب / السِّنْجاب يَرْسُمُ الحَرْف» | No (field never displayed) | None |
| Step 7 line 3 | «نَرْسُمُ عَلَيْها بِالأَصْوات» | Yes | D-VOCAB-06 |
| Steps 5 / 6 | `MaIntro08_SayIt`, `MaFactory18_Goodbye` | Yes (played) | Content unverified — D-VOCAB-03 |

Dormant code that still contains example words (drawn by nothing a child
can reach; listed and enforced in the test): `sa_balloons.dart`
(samakaCard), `seen_stage_paint.dart` (word card), `seen_paint.dart` (legacy
frame painter), `ma_art.dart` (wordCard), `clip_scene_paint.dart`
(fruitAndWord). Their recordings stay in the bundle, unplayed.

## 3. Tests

`test/unit/fth01_vocabulary_policy_test.dart` (14 tests):
- the letters-only switches are off;
- the shipped pack teaches only ra/sa/ma and «رَسَمَ», and names no
  example-word ids;
- a source scan: an example word in any string literal outside the five
  dormant painters fails the test (fragments catch split spans);
- the 20 forbidden recordings exist (the list is not stale);
- all nine steps played end to end (each recording "playing" for its real
  length from the asset manifest): nothing forbidden is heard; per-frame
  checks per step (no scene 3, no decoy orbs on step 2, no word card on
  step 3, no samaka target, no banana phase, no fruit or gate, only ra/sa/ma
  bubbles and tiles, «رَسَمَ» is the only word built); step 9's extra card
  words must be exactly the two pending D-VOCAB-02;
- every v1 step 4 / step 6 checkpoint migrates into today's rounds only.

`test/widget/home_screen_test.dart`: Home shows none of the four words;
the iris transition (observed) carries no word.

Full restores of old saves with nothing forbidden heard: 
`sa_balloon_checkpoint_test`, `ma_factory_checkpoint_test`, and through the
path in `step_resume_test`.

## 4. Decisions needed (not engineering guesses)

- **D-VOCAB-02 (step 9 round 4).** The "find رَسَمَ" round shows two other
  arrangements of the same letters, «سَمَرَ» and «مَرَسَ», which are real
  Arabic words; a wrong card blends its sounds aloud. Every arrangement of
  ر/س/م with fathas is a real or plausible word. Options: (a) keep, with
  specialist approval of the two words; (b) keep the cards but do not
  voice a wrong card; (c) replace the distractors with non-joined tile
  rows of the same letters; (d) remove round 4 (changes the approved
  journey). Recommended: ask the specialist; (b) is the smallest change if
  the words are not approved.
- **D-VOCAB-03.** Listen to `MaIntro08_SayIt.m4a` (step 5, after the three
  «مَ») and `MaFactory18_Goodbye.m4a` (step 6). They were recorded for the
  banana version; if either names «مَوْزَة», it must be re-recorded or
  replaced. No speech tool was available here; an acoustic comparison was
  inconclusive.
- **D-VOCAB-04.** Confirm the Home cards without words (PDF p7, p14 support
  it). Also review the open card's art (`card_rasama_art.svg`): if it shows
  drawing, it hints the meaning of «رَسَمَ» before measurement (p3).
- **D-VOCAB-05.** «رَسَمَ» is shown on the path before the child has played
  (PDF p5 shows it there). PDF p28 asks for probe words "not seen on screen
  and not heard in the session"; with a baseline cold read of «رَسَمَ»,
  the baseline must be taken before the child first opens the path.
- **D-VOCAB-06.** Step 7's «نَرْسُمُ عَلَيْها بِالأَصْوات» uses the target
  word's root (and its meaning) before the reading is measured (PDF p14:
  «رَسَمَ» not pronounced before measurement). Keep, or re-record without
  «نَرْسُمُ».
- **D-RUN-01 (step 2).** The PDF's run has ر/س/م on the path (p14); the
  journey's run comes before the سَ and مَ intros, and p3 forbids a letter
  as a distractor before it is introduced. The engine supports distractor
  letters from the pack (the fixture shows it); the shipped step 2 has
  none. Options: accept ر only in step 2, or add a later run activity
  (journey change).
- **D-PROBE-01.** The PDF's cold read after Game 4 and before the meaning
  picture is not built; the baseline before step 1 is. Both are kept
  separate.

## 5. Resolutions (client decisions, 2026-12-13)

| Decision | Resolution | Implementation | Evidence |
|---|---|---|---|
| D-VOCAB-02 | Option (b) | `trail_game.dart` `_choose`: a wrong card is no longer blended aloud. Wobble, wobble SFX, «هٰذِهِ لَيْسَتْ رَسَمَ» at the same 1.9 s, input lock, simplify-after-two and retry unchanged | `trail_game_test`: "selecting «سَمَرَ» or «مَرَسَ» never plays its pronunciation" (no letter recording, no blend, still "not this one", the word still wins); `trail_story_test` beat order updated |
| D-VOCAB-04 | Keep Home word-free | No change | `home_screen_test` |
| D-VOCAB-04 art | **Issue, left unchanged (needs approval)** | `assets/ui/card_rasama_art.svg` shows an easel holding a painted landscape, a paintbrush with paint on its tip and paint drops, and three letter bubbles. Painting/drawing is the meaning of «رَسَمَ»; the card is on Home, before the baseline cold read (PDF p3: no picture that reveals the word's meaning before the independent reading when it is measured). Note: the PDF's own FTH-01 fantasy is a magic painting (p14), so the theme itself is the PDF's; the question is whether this card may appear before the baseline. Also: line 41's XML comment contains a character strict XML parsers reject (flutter_svg renders it). | — |
| D-VOCAB-05 | Baseline only before the path is first seen | Before: a baseline was accepted until step 1 was *completed*, so a child could open the path (seeing «رَسَمَ»), leave, and still get a baseline stored as `unseenVerified: true`. Now `ProgressRepository.pathSeen()` (any `adventure_open` for the child) makes `beginColdRead`/`finishColdRead` refuse it and the adult screen shows it as blocked. A done baseline is shown as "already recorded" and never repeated. The baseline stays optional and adult-initiated (PDF p14: the adult *can* open it); making it mandatory before the path would block play until an adult is present — not done without a decision | `cold_read_test` (path seen → refused; other child unaffected); `cold_read_screen_test`: real flow Home → adult gate → baseline (nothing heard) → CTA → path → returning shows "already"; and child-opens-path-first → blocked, no evidence, no `observer_open` |
| D-VOCAB-06 | No approved replacement exists | Unchanged. Only one take exists (`assets/GamePlay5/Paint03_Explain.m4a`; script row 3 in `docs/step7_paint_voice_script.md`: «… نَرْسُمُ عَلَيْها بِالأَصْوات!»). `Join04_Explain` / `Trail03_Explain` are other steps' lines. **A new, specialist-approved recording is required.** | — |
| D-RUN-01 | Step 2 stays رَ only | Unchanged; pack validator refuses سَ/مَ in step 2 (`content_pack_test`), audit asserts no decoy orb (`fth01_vocabulary_policy_test`) | — |

### Recordings awaiting a human listen (not modified, not verified)
| Recording | Asset path | Played at |
|---|---|---|
| `MaIntro08_SayIt` | `assets/GamePlay4/MaIntro08_SayIt.m4a` (`MaIntroVoice.sayIt`, `lib/engines/ma_common/ma_voice.dart:59`) | Step 5, right after the third «مَ» stamp: `lib/engines/ma_intro/ma_intro_game.dart:492`, then the silent "say it" pause. (Line 506 is the dormant banana branch.) |
| `MaFactory18_Goodbye` | `assets/GamePlay4/MaFactory18_Goodbye.m4a` (`MaFactoryVoice.goodbye`, `ma_voice.dart:107`) | Step 6 finale: `lib/engines/ma_factory/ma_factory_game.dart:918` (after "say مَ"), and `:372` when a save restores straight to the finale |

### Observed, not changed (outside the authorised change)
In step 9 round 4 a finger may also *slide* across a card before choosing;
each letter sounds as the finger reaches it (`_cardMove`, the Sound Trail
"each unit sounds once" mechanic). On a wrong card this sounds its letters
one by one (e.g. سَ … مَ … رَ). It is not the selection and not a blended
pronunciation, so D-VOCAB-02 (b) does not cover it; a decision is needed
if the letters of a wrong card should not sound either.
