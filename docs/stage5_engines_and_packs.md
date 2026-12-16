# Stage 5 — engines and content packs

The PDF is `docs/Osratouna_Fatha_Bible_v2.pdf` (35 pages). This note maps the
engine and content-pack requirements, then records what Stage 5 built.

The nine-step journey is unchanged. The four engines sit under those steps
and now read their educational content from a pack.

## 1. The four engine types

Identified from the PDF. Not renamed and not replaced.

| PDF id | Name | Pages | Registry key | Where it plays today |
|---|---|---|---|---|
| ENG-G01 | Pop & Catch | p5, p9–10 | `pop_catch` | Step 4 balloons, Step 6 factory, Step 7 paint. Three skins, one engine. |
| ENG-G02 | Thaloob Run | p5, p11 | `thaloob_run` | Step 2 |
| ENG-G05 | Al-Wasl Magic | p5, p13 | `wasl_magic` | Step 8 |
| ENG-G06 | Sound Trail / Blend | p5, p13 | `sound_trail` | Step 9 |

Page 9 says the developer builds engines, not a screen per word, and that
G03 and G04 are described so the structure can grow. Page 12 marks
ENG-G03 Search & Discover and ENG-G04 Drag & Build as deferred (مصمَّم، مؤجَّل).
A pack that names either is rejected. They are not a fifth or sixth MVP engine.

Steps 1, 3 and 5 are letter intros. They are not one of the four engines.

## 2. PDF requirement map

| Requirement | Pages | Stage 5 |
|---|---|---|
| Build the four engines; defer G03 and G04 | p5 §2.1–2.2, p9, p12 | The four ids are the only ones a pack may name. |
| An engine takes config and does not keep the activity word in its source | p23 §8.2 | Rounds, letters, run letter, trail word and trail audio paths come from the pack. |
| Registry keys `pop_catch`, `thaloob_run`, `wasl_magic`, `sound_trail` | p23 §8.3 | `EngineRegistry.open`. |
| Events out, snapshot and restore | p23 §8.2, p10–13 | Existing `LearningEventSink` and checkpoint snapshot/restore. No second event system. |
| Adventure `contentVersion` `fatha_2.0.0`, engines in the activity graph | p25 §9.1 | The shipped pack version is `fatha_2.0.0`. The nine screens still choose the step; each engine then loads its activity. |
| Activity config: engine, skin, rounds, targets | p25 §9.2 | Pop & Catch activities carry mode, targets and skin. |
| AssetManifest path + checksum | p26 §9.3, p29 CONTENT-01 | The three letter recordings named by the packs are listed with sha256. `verifyFiles` checks the bytes. |
| A second fixture changes letters, audio or skin with no engine edit | p5, p6, p26, p29 DATA-01 | `fixture_2.0.0`. Same Dart classes. |
| Invalid or missing content fails and is not applied | p29 CONTENT-01 | `ContentPackException` before a game is returned. A bad checksum, an unknown engine, a quota other than 3, or a bad file hash is rejected. |

Page 23 also shows a literal `LearningGameEngine` class with `preload`,
`build`, `events`, `snapshot`, `restore` and `dispose`. The same page says
the contract matters more than that class name: config in, events out,
save and restore, and the engine does not know the activity word as source.
Stage 5 follows that contract on the existing Flame games. It does not add
a second widget tree or a second checkpoint type.

## 3. What the games load

`ContentCatalog.fatha` is the default. Passing `ContentCatalog.fixture`
uses the same class.

| Engine | Activity | Fatha (the journey) | Fixture |
|---|---|---|---|
| pop_catch | `sa_balloons` | seen × 3, then samaka × 1. Skin `lantern_rooftops`. | seen × 2, seen × 2. Skin `lantern_rooftops_alt`. |
| pop_catch | `ma_factory` | cube stage, then banana stage, three of each. Decoy order apple, carrot, cupcake. | Same targets and count. Decoys reversed. Skin `letter_factory_alt`. |
| pop_catch | `paint` | سَ، رَ، مَ، سَ، رَ، مَ. Six rounds. | مَ first. Same shape: each letter twice, never twice in a row. |
| thaloob_run | `ra_run` | رَ, quota 3. | سَ, quota 3. The orb text uses the pack glyph. |
| wasl_magic | `join` | Five rounds ending in رَسَمَ. | Five rounds ending in مَسَرَ. Same prompts. |
| sound_trail | `trail` | Word رَ سَ مَ. Item id `rasama`. Audio paths from the pack, matching the existing letter files. | Word مَ رَ سَ. Item id `marsa`. Same audio files, read from the pack. |

Difficulty that the journey already shipped stays fixed in the validator:
factory count 3, run quota 3, paint's six-round shape, join's five prompts.
A pack that asks for something else is rejected. Hint delays are untouched
(7 s on steps 4, 7, 8 and 9; 8 s on step 6).

The join intro still demonstrates the engine rule that رَ does not hold the
next letter (`demoA`, `demoB`). Those two pairs are the engine's
demonstration, not the five activity rounds.

Samaka and the banana stage are still in the fatha pack. VOCAB-01 was not
applied.

## 4. Files

Created:

- `assets/content/fatha_2.0.0.json`
- `assets/content/fixture_2.0.0.json`
- `lib/data/content_pack/content_pack.dart`
- `lib/data/content_pack/pack_sources.dart`
- `lib/engines/engine_registry.dart`
- `lib/engines/content/engine_content.dart`
- `test/unit/content_pack_test.dart`

Changed so the games read the pack:

- `lib/engines/sa_balloons/sa_balloon_game.dart`
- `lib/engines/ma_factory/ma_factory_game.dart`
- `lib/engines/paint/paint_game.dart`
- `lib/engines/thaloob_run/thaloob_run_game.dart`
- `lib/engines/thaloob_run/run_world_paint.dart` (orb glyph from the pack)
- `lib/engines/join/join_game.dart`
- `lib/engines/trail/trail_game.dart`
- `pubspec.yaml` (`crypto`, `assets/content/`)
- `test/unit/paint_game_test.dart`, `paint_checkpoint_test.dart`, `paint_voice_mapping_test.dart`
- `test/unit/join_game_test.dart`, `join_checkpoint_test.dart`

The path screens were not edited. They construct the games with no pack, so
they play fatha.

## 5. Left open on purpose

These are not prerequisites of the pack loader. They stay open.

- VOCAB-01: Step 1 example and Home transition, Step 4 samaka, Step 6 banana and fruit distractors. The final Step 9 رَسَمَ activity stays.
- The PDF cold read after Game 4. The baseline before step 1 is a separate, already-built probe.
- The specialist transfer-word bank.
- The 48-hour retention probe.
- Hint timing 7–8 s versus the PDF's 4–6 s.
- A full event-name trace recorded by playing every game. The Stage 3 sink tests still pass; this stage did not add a playthrough trace.
- Opening-story checkpoints. Intros and the opening of a round game still restart.
- Physical iPhone and Android checkpoint tests.
- `test/tmp_screenshot_test.dart` still hangs and was not run.
- Scene backgrounds do not swap with the skin id. The id is loaded. Letter colors follow the letter the pack selects. The fixture reuses the three letter recordings; it does not add new audio files.

No schema change. No second database. Stage 6 was not started.

## 6. Tests

Targeted run (content pack, paint, join, trail, run checkpoint, run level,
cold read, session recorder): **105 passed, 0 failed**.

Full suite on 2026-12-13, excluding `test/tmp_screenshot_test.dart`:
**357 passed, 6 skipped, 0 failed**. The six skips are the existing golden
tests. Stage 4's suite was 352 passed and 6 skipped; the five new tests are
`content_pack_test.dart`. `test/tmp_screenshot_test.dart` was not run.

The fatha games in that run still show the original rounds: balloons
seen × 3 and samaka × 1, paint starting on سَ, run quota 3 and glyph رَ,
join ending on رَسَمَ, trail word ra-sa-ma with item id `rasama`.

The fixture run uses the same runtime types and different content: balloon
slot count 2, paint starting on مَ, run glyph سَ, join ending on ma-sa-ra,
trail word ma-ra-sa.

Invalid JSON, a bad document checksum, format 9, engine `search_discover`,
and a run quota of 4 all throw `ContentPackException`. A document whose
asset hash does not match the file fails in `verifyFiles` and does not
replace the loaded fatha pack.
