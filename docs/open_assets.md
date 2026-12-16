# Open assets — still missing for FTH-01

Short list of gaps after the approved copy into `assets/packs/fatha_1_0_0/`.

| Gap | Notes |
|---|---|
| **Music bed** | No loop under §12; nothing copied. |
| **Short SFX set** | Need pop, collect, soft miss, star (and similar). Old `success.m4a` / `fail.m4a` were skipped (too long / silence-padded). |
| **Dedicated hint line** | No clear “hint after 2 wrongs / idle” VO; only instruction/pickup/retry extras. |
| **Per-letter intro clip audio confirmed** | `FTH-01-LTR-*` and `FTH-01-CLIP-*-PHRASE` exist but are **UNVERIFIED by ear**; clip steps also need timing markers later. |
| **Brush / basket props** | Not in File 2; controller will need props for paint / catch skins. Bike/Car skipped for now. |
| **Thaloob Rive rig** | SVGs are part sheets only; `FTH-01-THALOOB.riv` not authored yet (enter/run/jump/stumble/cheer/paint/giggle + §7.1 reach still to animate). |

See also: `docs/asset_audit.md`, `docs/thaloob_asset_inventory.md`, `assets/packs/fatha_1_0_0/SOURCE_MAP.md`.

## 2026-11-23 — Home / Thaloob gaps (M2/M3)

| Gap | Notes |
|---|---|
| **Looping wave as first-class state** | Wave pose exists; Home pins it with `play(wave, loop: true)`. Not a separate Rive clip. |
| **Pupil-only lookAt** | Rig looks via eye-layer / head look offset, not a dedicated pupil mesh like the HTML fox. Closest: `lookAt`. |
| **UI SFX real playback** | Placeholders on disk; `AudioManager` does not decode/play yet (no audio package justified). |
| **Avatar fox chrome** | Home uses a simple face icon in the avatar circle, not the HTML fox SVG (Thaloob must not be used as avatar art). |

## 2026-11-24 — Adventure Path gaps

| Gap | Notes |
|---|---|
| **Per-step game / clip screens** | Iris hold marks the step done and returns to the path. Real ENG-G01/G02/G05/G06 + clip players not built. |
| **Observer cold read** | Between step 9 and celebration — skipped here; own screen later. |
| **Star fly-to-counter animation** | Celebration increments stars; HTML flying star tween not ported yet. |
| **Path checkpoint persistence** | Progress resets on leave; PathRunner / Checkpoint wiring later. |
| **Hop SFX** | Uses `ui_pop` as stand-in for HTML hop tone. |
