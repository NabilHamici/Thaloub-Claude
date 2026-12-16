# Ra clip + run — Flame parity checklist

Source of truth: `assets/games/thaloob_run.html` (keep for comparison; not production runtime).

## Runner CFG

| Key | Value |
|---|---|
| target | رَ |
| quota | 3 |
| speed | 340 |
| groundY | 590 |
| foxX | 930 |
| dir | -1 (RTL) |
| jump.v / jump.g | 1150 / 2500 |
| stumbleMs / stumbleSpeed | 900 / 0.35 |
| paper w0–w1 | 6100–11600 |
| RUN_U | 1.5 |

Obstacle half-boxes (`OBK`): mush 50×46, stump 56×62, tent/tentlog 74×94, bushP 52×58.

Level script: see `lib/features/ra_run/ra_run_config.dart` `buildRaLevel()`.

## Clip timeline

| Marker | Value |
|---|---|
| END | 15.9 s |
| CUTS | 5.0, 8.2, 11.6 |
| PULSES / letter SFX | 1.3, 5.4, 6.2, 7.0, 14.4 |
| Handoff | 15.6 → complete (clip-only mode) |
| Clip U | 2 (shot 3: 1.8) |

## Thaloub poses

idle, wave, talk, hmm, point, paint, giggle, cheer, jumpUp, run, stumble, **leap** (side, airborne).

Art: `assets/dev/thaloob_spike/{front,side}/*.svg` (client FRONT / Q3-SIDE splits). Same kinematic core as HTML `thaloob_rig_core.js`.

## Audio map (pack — UNVERIFIED by ear)

| Moment | Pack asset |
|---|---|
| Letter teach | `assets/packs/fatha_1_0_0/audio/FTH-01-LTR-RA.m4a` |
| Clip phrase | `…/FTH-01-CLIP-RA-PHRASE.m4a` |
| Word رُمّانة | `…/FTH-01-WORD-RASAMA.m4a` |
| Your turn / handoff | `…/FTH-01-TURN.m4a` |
| Collect ر | `…/extra/FTH-01-PICKUP-RA.m4a` |
| Success | `…/FTH-01-SUCCESS-SHORT.m4a` |
| Start | `…/extra/FTH-01-LETS-START.m4a` |
| UI whoosh/pop | `assets/audio/ui/placeholder_*.wav` until dedicated SFX exist |

No `speechSynthesis`. No Google Fonts — use bundled Cairo / Reem Kufi.

## Known visual gaps vs HTML

- Mic UI / cloud burst leaves: simplified Flame equivalents.
- Particle counts may be lower for performance.
- Inline HTML DOM paths vs pre-split SVG layers: same client art source; layer set is the spike extract.
