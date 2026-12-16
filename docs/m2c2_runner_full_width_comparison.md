# M2-C.2 — Runner Full-Width Landscape

**Date:** 2026-11-26  
**Reference:** M2-C.1 letterbox bleed (`docs/m2c1_frames/sim/iphone17pro_viewport.png`)  
**Native:** `RaRunnerScreen`, `GameDesignStage(expandWidth)`, `applyRunnerCamera`, `RunWorldPaint(stageW:)`

## 1. Root cause

M2-C.1 fixed the *appearance* of letterboxing (jungle wash instead of dark pillars) but kept a **fixed 1280×720 contain-fit stage**:

| Layer | Behavior before M2-C.2 | Effect on iPhone 17 Pro landscape |
|-------|------------------------|-----------------------------------|
| `GameDesignStage` | `FittedBox(BoxFit.contain)` child always 1280×720 | Side bands inside the safe area |
| `FixedResolutionViewport(1280×720)` | Visible world locked to 16:9 | Extra display width unused by gameplay |
| `RunWorldPaint` | Hardcoded `Rect … 1280×720` | Sky/canopy/ground stopped at design edges |

So the composition stayed a centered 16:9 scene. The green bands were empty host chrome, not more forest.

Pixel proof (same 2622×1206 sim capture):

| Shot | Start-overlay / content span | Side inset |
|------|------------------------------|------------|
| M2-C.1 before | purple **2036** px | **293** + **293** (safe inset + contain letterbox) |
| M2-C.2 start overlay | purple **2250** px | **186** + **186** (safe inset only ≈ 62 logical) |

Extra gameplay width ≈ **214** device px inside the same safe area.

## 2. Responsive strategy

**Height-locked expand** (same idea as home `DesignStage.canvasFor`, runner-only):

1. Keep design height **720**.
2. When available aspect ≥ 16:9:  
   `worldWidth = availableWidth × 720 / availableHeight` (≥ 1280).
3. When narrower than 16:9: keep **1280×720** and contain-fit (letterbox top/bottom) so gameplay is never cropped.
4. Flame `FixedResolutionViewport` resolution matches that canvas (not a second 1280 lock).
5. Environment paint uses `stageW` so sky, canopy, trees, path, paper, particles wrap/fill the wider frame.
6. Thaloub stays the same margin from the facing edge (`worldWidth − 350` for RTL).
7. HUD anchors to visible edges (home left, stars right, slots/countdown/CTA at `midX`).

Not used (and rejected): stretch, cover-crop, uniform object scale-up, flat overpaint of bands.

## 3. Implementation

| File | Change |
|------|--------|
| `lib/engines/common/game_design_stage.dart` | `GameStageFit.expandWidth` + `expandingCanvasFor` |
| `lib/engines/common/design_camera.dart` | `applyRunnerCamera` height-locked resolution |
| `lib/features/ra_run/ra_runner_screen.dart` | expand-width stage; bleed painter no longer needed |
| `lib/engines/thaloob_run/thaloob_run_game.dart` | `worldWidth` / fox / HUD / catch burst mid; deferred `_queueOrb` |
| `lib/engines/thaloob_run/run_world_paint.dart` | `stageW`-aware layers |
| `test/widget/game_viewport_test.dart` | expand assertions |
| `test/widget/m2c2_full_width_frames_test.dart` | wide/narrow native frames |

Step 1 clip remains **contain-fit** (unchanged).

## 4. Visual verification

### Simulator — iPhone 17 Pro landscape

| Moment | Path | Notes |
|--------|------|-------|
| Before (M2-C.1) | `docs/m2c2_frames/sim/00_m2c1_before_letterbox.png` | Centered 16:9 + green bands |
| Start overlay | `docs/m2c2_frames/sim/01_iphone17pro_start_overlay.png` | Overlay fills safe area |
| Forest run | `docs/m2c2_frames/sim/02_iphone17pro_forest_run.png` | Continuous forest; outer wash = SafeArea/notch only |

### Native paint — wide (1560×720) vs narrow (1280×720)

| Moment | Wide | Narrow |
|--------|------|--------|
| Countdown | `native/wide_01_countdown.png` | `native/narrow_01_countdown.png` |
| Forest run | `native/wide_02_forest_run.png` | `native/narrow_02_forest_run.png` |
| Letter collect | `native/wide_03_letter_collect.png` | `native/narrow_03_letter_collect.png` |
| Finish gate | `native/wide_04_finish_gate.png` | `native/narrow_04_finish_gate.png` |

Wide frames keep object scale and add horizontal environment; narrow matches the original 16:9 design box.

## 5. Tests

| Suite | Result |
|-------|--------|
| `flutter analyze` (touched libs) | Pass (info-only) |
| `test/widget/game_viewport_test.dart` | Pass — expand on wide, 1280 on 16:9, clip contain unchanged |
| `test/unit/letter_catch_test.dart` | Pass — burst / fly / freeze preserved |
| `test/widget/m2c2_full_width_frames_test.dart` | Pass — frames + expand smoke |
| iPhone 17 Pro sim (`--dart-define=RA_RUN=1`) | Pass — overlay/content fill safe width |

## 6. Limitations

- **SafeArea notch bands** remain outside the game (≈186 device px). That is system inset, not 16:9 letterboxing. Filling into the Dynamic Island would risk clipping HUD taps.
- **Parallax / particle density** scales with width; prop placement still follows the original level script (no invented geometry).
- **God-ray softness** and M2-D HUD polish remain out of scope.
- Concurrent `_queueOrb` during collision iteration was hardened (snapshot + deferred add) so wide-session runs do not throw `ConcurrentModificationError`.

Do **not** start M2-D without review. No production version bump.
