# Engine architecture, content packs and the asset manifest

For developers continuing the project. Spec: `docs/Osratouna_Fatha_Bible_v2.pdf`
(p5, p9–13, p23–26). State: Stage 6, 2026-12-14.

## 1. Layers

```
Home → Fatha path (9 steps, the approved journey)
          │ launches one step
          ▼
   Step screen (lib/features/*)  ── session, checkpoint, event sink from ProgressRepository
          │ constructs
          ▼
   Flame game = one of the 4 engines (lib/engines/*), configured by an activity
          │ reads
          ▼
   ContentPack (assets/content/<version>.json)  ──► AssetManifest (assets/content/asset_manifest.json)
```

Steps 1, 3, 5 are letter intro clips (PDF §10.2), not engines.

| Engine (PDF) | Registry key | Activities in FTH-01 | Game class |
|---|---|---|---|
| ENG-G01 Pop & Catch | `pop_catch` | `sa_balloons` (mode `count_targets`), `ma_factory` (`decoy_stages`), `paint` (`choice_rounds`) | `SaBalloonGame`, `MaFactoryGame`, `PaintGame` (three skins of one engine type) |
| ENG-G02 Thaloob Run | `thaloob_run` | `ra_run` | `ThaloobRunGame` |
| ENG-G05 Al-Wasl Magic | `wasl_magic` | `join` | `JoinGame` |
| ENG-G06 Sound Trail / Blend | `sound_trail` | `trail` | `TrailGame` |

G03 Search & Discover and G04 Drag & Build are designed, not built (p12);
a pack naming them is rejected.

## 2. Engine contract (PDF p23 §8.2)

Every engine game:
- **config in:** `Game(pack: ContentPack?)`; `EngineRegistry.open(pack, activityId, engineId:)`
  returns the activity or throws `ContentPackException` before anything is
  built. Letters, rounds, decoys, distractors, quota, word, letter audio and
  skin come from the pack (`lib/engines/content/engine_content.dart`).
- **events out:** `LearningEventSink` (`prompt`, `attempt`, `hint`, `event`);
  the path passes a `SessionRecorder` that writes attempts and PDF §11.1
  events to SQLite. Gameplay never writes reading evidence.
- **snapshot / restore:** `onCheckpoint(GameCheckpoint)` at safe points;
  `resume: GameCheckpoint?` restores. Each game has `checkpointVersion`,
  `acceptsCheckpoint` and strict parsing; steps 4 and 6 also `migrateV1`.
- **dispose:** `cancelForExit()` / `onRemove` stop voice and loops.

Engine-level rules that are code, not content (PDF p22): Arabic joining
from Unicode joining types (`lib/core/arabic/arabic_joining.dart`),
logical-order RTL, one speech channel (`VoiceLineDirector` → `AudioManager`).

## 3. Content pack (format 2)

`assets/content/fatha_2.1.0.json` (shipped) and `fixture_2.1.0.json`
(DATA-01 test pack). Generated from `tool/content_src/*.json` by
`python3 tool/gen_content_packs.py`, which also writes
`lib/data/content_pack/pack_sources.dart` and the asset manifest.

Top-level fields: `format`, `id`, `contentVersion` (`name_x.y.z`),
`adventureId`, `word` (itemId, text, letters), `letters` (id, glyph =
one Arabic letter + fatha in logical Unicode, color, deep, audio, audioMs),
`skins` (id, tint or null), `assets` (letter recordings + sha256),
`assetManifest` (path + sha256), `activities`, `transferWords`, `checksum`
(sha256 of the canonical JSON without `checksum`).

Validation (`lib/data/content_pack/content_pack.dart`) rejects, before any
game is built: bad JSON or checksum, unknown format, unknown or deferred
engine, undefined skin or letter, presentation forms, a word whose text is
not its letters, a distractor/decoy not in the activity's `introduced` list
(PDF p3, p25 `introduced_only`), the removed سمكة / banana content,
shapes the engine's recorded lines depend on (paint 2-2-3-3-3-3; join's
five prompts, ر first in `tryIt`, the word round = the pack word), and
transfer words without an approver/date or using untaught letters.

## 4. Asset manifest (PDF p26 AssetManifest, CONTENT-01)

`assets/content/asset_manifest.json`: every bundled asset (265) with
`assetId, type, locale, path, sha256, durationMs, approvalStatus`.
`ContentPack.verifyFiles` checks the pack's assets and the manifest hash;
`content_pack_test` checks every manifest checksum and that no bundled file
is missing from it. `approvalStatus` is `pending_review` for delivered
assets (nothing in the repository records an approval) and `placeholder`
for the four UI placeholders.

## 5. Adding a new adventure without engine changes

1. Copy `tool/content_src/fatha.json` to a new source; set `id`,
   `contentVersion`, `adventureId`, `word`, `letters` (with their
   recordings added under `assets/…` and listed in `assets`), skins and
   activities. Only letters/words approved by the specialist (PDF p3).
2. Add new recordings/art to a bundled folder and to `BUNDLE` in the
   generator if the folder is new; run `python3 tool/gen_content_packs.py`.
3. Add the source to `ContentCatalog` (or load it the same way) and pass
   the pack to each game: `TrailGame(pack: myPack)` etc.
4. `flutter test test/unit/content_pack_test.dart` — the pack must parse,
   checksum and verify its files.
5. Limits that are engine content today (need code or recordings): the
   recorded prompt lines of each skin (e.g. the balloon skin's lines name
   س; join's word line says رَسَمَ; the trail word line). A new adventure
   needs its own recorded lines; the fixture shows letters/decoys/skins
   swapping with no engine edit.

## 6. Persistence

SQLite, schema v3 (`lib/data/local_store/migrations.dart`): profiles,
step progress, rewards (UNIQUE per child/policy/adventure/step), sessions,
checkpoints, attempts, events, reading_evidence (UNIQUE per
child/probe/item/round), mastery (v3). Migrations are additive; a newer or
corrupt database is moved aside and a fresh one created.
