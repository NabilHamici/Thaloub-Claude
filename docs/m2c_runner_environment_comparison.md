# M2-C — Thaloub Run Environment Visual Comparison

**Date:** 2026-11-26  
**Reference:** `assets/games/thaloob_run.html` (`forest` / `lane` / `scenery` / `fireflies` / `leaves` / `paperPass` / `drawOb` / `#gsun` / `#rays` / `#gsky2`)  
**Native:** `lib/engines/thaloob_run/run_world_paint.dart` + `_WorldLayer` in `thaloob_run_game.dart`  
**Scope:** Environment art only. Gameplay physics, collisions, level script, and Thaloub rig unchanged. M2-D HUD/VFX not started.

## Verdict

Runner environment density is restored to strong HTML parity for lighting, canopy, path, paper pass, scenery props, and obstacle detailing. Remaining gaps are CSS-vs-canvas god-ray softness and M2-D chrome/effects (explicitly out of scope).

## How frames were captured

| Source | Method | Path |
|--------|--------|------|
| Native world paint | `flutter test test/widget/m2c_runner_frames_test.dart` (Cairo loaded; Thaloub as orange marker) | `docs/m2c_frames/native/*.png` |
| HTML reference | Local `http.server` + `__t.warp(u)` / pause + browser screenshots | `docs/m2c_frames/html/m2c_html_*.png` |
| iPhone 17 Pro sim | `flutter run --dart-define=RA_RUN=1` | `docs/m2c_frames/sim/iphone17pro_run.png` |

Native harness paints the full environment without the SVG puppet (marker stands in). HTML frames include HUD + Thaloub SVG; compare environment layers, not HUD chrome (HUD is M2-D).

## Moment checklist

| Moment | Native | HTML | Notes |
|--------|--------|------|-------|
| 1. Countdown / initial world | `native/01_countdown.png` | `html/m2c_html_01_countdown.png` | Canopy vines, shafts, fireflies, leaves, path dashes, lilies, frog/logs |
| 2. Forest run | `native/02_forest_run.png` | `html/m2c_html_02_forest_run.png` | Parallax trees + ribbon |
| 3. First obstacles | `native/03_first_obstacles.png` | `html/m2c_html_03_first_obstacles.png` | Spotted mushrooms, stump rings/moss |
| 4. Detailed environment | `native/04_detailed_env.png` | `html/m2c_html_04_detailed_env.png` | Tent / props mid-course |
| 5. Orbs / platform | `native/05_orbs_platform.png` | `html/m2c_html_05_orbs_platform.png` | Platform tufts + glowing orb |
| 6. Paper pass | `native/06_paper_pass.png` | `html/m2c_html_06_paper_pass.png` | Lined page, doodles, bush rows, candy beads at edges |
| 7. Approaching finish | `native/07_approaching_finish.png` | `html/m2c_html_07_approaching_finish.png` | Sunset wash begins; gate+star |
| 8. Finish gate | `native/08_finish_gate.png` | `html/m2c_html_08_finish_gate.png` | Full sunset + gate star |

## Feature status (M2-C)

### Lighting and atmosphere

| Feature | Status | Notes |
|---------|--------|-------|
| Sky gradient `#gsky` | **MATCHED** | Same stops as HTML |
| Sun disc `#gsun` | **MATCHED** | 520px radial at x=1050; descends with sunset |
| God rays `#rays` | **PARTIAL** | Conic wedges + 6s opacity pulse; CSS soft blend ≠ canvas wedges |
| Sunset `#gsky2` + orange wash | **MATCHED** | Opacity `tn` under forest; `rgba(255,140,60,.2*tn)` after fireflies |
| Fireflies `G.ff` | **MATCHED** | 18 particles, same motion / radial glow |
| Falling leaves `G.lv` | **MATCHED** | 12 leaves, colours + spin + drift |

### Forest environment

| Feature | Status | Notes |
|---------|--------|-------|
| Light shafts | **MATCHED** | 22px bars, parallax `u*0.05` |
| Far / mid tree layers | **MATCHED** | PAL_FAR / PAL_MID + highlight blobs |
| Canopy scallop + sparkles | **MATCHED** | |
| Canopy vines + leaf clusters | **MATCHED** | 9 vines |
| Path grass + teal lane | **MATCHED** | |
| Path dashes | **MATCHED** | Moving stitch marks |
| Lily pads / flowers | **MATCHED** | Pink petals + gold center |
| Separate “bird” prop | **N/A** | Not present in HTML SoT (audit aspirational) |

### Background decoration

| Feature | Status | Notes |
|---------|--------|-------|
| Paper lined page | **MATCHED** | `#FFFDF4` + blue rules |
| Pink margin rules | **MATCHED** | |
| Doodles (star/heart/spiral/sun) | **MATCHED** | |
| Bush rows (parallax) | **MATCHED** | |
| Candy edge beads | **MATCHED** | Teal / green alternation on paper edges |
| Floating logs + frog | **MATCHED** | `scenery()` |

### World props

| Feature | Status | Notes |
|---------|--------|-------|
| Mushroom spots | **MATCHED** | |
| Stump gradient / moss / rings | **MATCHED** | |
| Tent seam + tentlog caps | **MATCHED** | |
| BushP highlights | **MATCHED** | |
| Platform grass tufts | **MATCHED** | |
| Sign shadow + stroke | **MATCHED** | |
| Finish gate star | **MATCHED** | |
| Ribbon colours `RIBC` | **MATCHED** | Restored to HTML `#FFC93C/#FF5470/#B38AFF/#7B3FE4` |
| Ribbon white highlight | **MATCHED** | |

### Explicitly deferred (M2-D)

| Feature | Status |
|---------|--------|
| Collect burst overlay | MISSING (M2-D) |
| Fly-to-slot letter | MISSING (M2-D) |
| Finish confetti | MISSING (M2-D) |
| HUD glass chrome / CTA sheen | PARTIAL → M2-D |
| Run dust puffs | PARTIAL → M2-D |

## Gameplay preservation

Unchanged by M2-C:

- Speed 340, jump v=1150 / g=2500, stumble 900 ms / 0.35
- Obstacle hitboxes and level spawn script (`buildRaLevel`)
- Collectible quota / orb freeze / teach-slow
- 1280×720 `FixedResolutionViewport` + contain-fit stage
- Thaloub rig / poses

## Tests

| Check | Result |
|-------|--------|
| `flutter analyze` (`lib/engines/thaloob_run`, `lib/features/ra_run`) | Pass (info-only lints) |
| `test/unit/ra_run_level_test.dart` (incl. RIBC) | Pass |
| `test/widget/game_viewport_test.dart` | Pass |
| `test/widget/ra_flame_host_test.dart` | Pass |
| `test/widget/m2c_runner_frames_test.dart` | Pass (writes native frames) |
| `test/unit/clip_intro_parity_test.dart` (Step 1 unchanged) | Pass |
| Adventure Path audio session tests | Pass |

## Performance observations

- Ambient particles are fixed-size lists (18 fireflies + 12 leaves); no per-frame allocation beyond transient `Paint`/`Path` in painters (same pattern as pre-M2-C world paint).
- God-ray wedges use three filled paths; cheaper than a full-screen conic shader, acceptable on iPhone-class devices.
- Paper pass still clips once per frame when inside paper band; unchanged algorithm from HTML.

## Remaining gaps

1. God-ray softness / exact CSS conic blend (**PARTIAL**).
2. M2-D HUD/VFX (burst, fly-to-slot, confetti, glass HUD, CTA) — not started.
3. Native harness frames omit Thaloub SVG (sim / live game has full rig).

## Files touched (M2-C)

- `lib/engines/thaloob_run/run_world_paint.dart` — full environment painter port
- `lib/engines/thaloob_run/thaloob_run_game.dart` — layer order, fireflies/leaves state
- `lib/features/ra_run/ra_run_config.dart` — `ribColors` → HTML `RIBC`
- `test/widget/m2c_runner_frames_test.dart` — frame capture
- `test/unit/ra_run_level_test.dart` — RIBC assertion
- `docs/m2c_runner_environment_comparison.md` — this document
- `docs/m2c_frames/native/`, `docs/m2c_frames/html/` — stills

**Stop:** M2-C complete. Do not start M2-D without review.
