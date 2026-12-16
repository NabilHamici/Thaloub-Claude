# Thaloob Home placement — diagnosis

Date: 2026-11-25. Screenshot: iPhone landscape sim (Dynamic Island left).

## a) Exact widget code that places Thaloob

**Pipeline**

1. `HomeScreen` → `Scaffold` → `DesignStage` → `LayoutBuilder` → `Stack(clipBehavior: Clip.none)`.
2. `DesignStage` (`lib/app/widgets/design_stage.dart`) builds a **canvas** with `canvasFor(screen)`:
   - If the window is wider than 16:9: `Size(screenW / (screenH/720), 720)`.
   - Else: `Size(1280, screenH / (screenW/1280))`.
   - Then `FittedBox(fit: BoxFit.fill)` maps that canvas onto the full window.
   - Relative to: **design canvas**, not raw screen pixels. No safe-area is applied.
3. Thaloob cluster: `_buildThaloobColumn(ThaloobHomeLayout.resolve(stage))` in `home_screen.dart`.
4. `ThaloobHomeLayout.resolve` (`lib/features/home/thaloob_home_layout.dart`) returns absolute `left/bottom/width/height` in **canvas** units from artboard fractions of 1280×720, then applies an eye-tuned `_seatNudge = 0.22`.
5. Three **independent** `Positioned`s in a nested `Stack`:
   - `PaintPool` at `(poolLeft, poolBottom, poolW, poolH)`
   - `ThaloobView` at `(fox.left, fox.bottom, fox.width, fox.height)`
   - `SpeechBubble` at `(sayLeft, sayTop)` with `maxWidth: sayMaxWidth`
6. Carousel / dock: `Positioned(left: NabilSpacing.railLeft /* 372 */, …)` — **fixed design constant**, not derived from the Thaloob column.

Hardcoded / fractional values (all relative to the **DesignStage canvas**):

| Token | Source | Value |
|---|---|---|
| fox slot | `_foxW/_foxH` × stage | `350/1280 × W`, `420/720 × H` |
| pool | `_poolL/B/W/H` × stage | `12,18,360,120` / artboard |
| seat nudge | `_seatNudge` | `0.22` of fox width (pulls feet left of disk) |
| rail left | `NabilSpacing.railLeft` | **372** (constant, ignores stage width) |
| bubble | computed from fox box | `left + 0.42×W`, `top ≈ head band` |

`ThaloobView` then calls `controller.setFitSize(Size(width,height))`. The rig's `heroFit` maps art pivot `(fx,fy)=(94,150)` to the **bottom-centre of that box** (`thaloob_rig.dart` `renderParts`).

## b) Thaloob art bounds (code SVG puppet, not Rive)

Front part viewBox (every layer): **`0 0 143.765 × 150.095`**.

Measured path extents (idle front layers):

| Part | x range | y range |
|---|---|---|
| Tail | -3.9 … 81.5 | 36.3 … 113.4 |
| Body | 72.1 … 114.9 | 28.6 … 106.4 |
| Head | 71.3 … 118.8 | 6.6 … 49.6 |
| Ears | 70.0 … 112.2 | 0.6 … 26.6 |
| Arm L (idle) | 107.4 … 143.5 | 45.1 … 93.8 |
| Feet | 68.8 … 119.5 | 144.6 … 149.7 |
| **Combined** | **-3.9 … 143.5** | **0.6 … 149.7** |

Rig anchors (art units):

- **Feet / ground pivot:** `(fx, fy) = (94, 150)` — `kFrontPivots`.
- **Head / neck:** `(94.5, 48)`; visual head centre ≈ `(95, 28)`.
- **Wave pose:** left arm rotates up; painted hand can leave the idle viewBox to the upper-right. `ThaloobView` uses `clipBehavior: Clip.none`, so the wave overhangs the fitted box.

`heroFit` scale: `u = min(boxW/143.76, boxH/150.10) * 0.98`, origin at box bottom-centre. Empty margin on the **right** of the viewBox (content ends ~114, viewBox 144) and a long **left** tail make the painted mass asymmetric inside the box.

## c) Runtime numbers (computed from current formulas)

`DesignStage.canvasFor` + `ThaloobHomeLayout.resolve` + fixed `railLeft=372`. Safe-area is **not** consumed by layout today (listed for the device).

| Device | Screen | Safe L | Canvas | Fox L‥R | Feet X | Pool disk X | Rail L | Fox∩Rail (box) |
|---|---|---|---|---|---|---|---|---|
| iPhone 14 land. | 844×390 | 59 | 1558×720 | **-73‥353** | **140** | **234** | 372 | box clear; **wave/tail overhang into cards** |
| iPhone 16 Pro land. | 932×430 | 59 | 1561×720 | -73‥354 | 140 | 234 | 372 | same |
| iPad 4:3 | 1024×768 | 0 | 1280×960 | -60‥290 | 115 | 192 | 372 | clear |
| iPad Pro 11 | 1194×834 | 0 | 1280×894 | -60‥290 | 115 | 192 | 372 | clear |
| Android 20:9 | 915×412 | 0 | 1599×720 | -75‥362 | 144 | 240 | 372 | overhang |
| 16:10 tablet | 1280×800 | 0 | 1280×800 | -60‥290 | 115 | 192 | 372 | clear |
| small Android | 640×360 | 0 | 1280×720 | -60‥290 | 115 | 192 | 372 | clear |

Observed on the attached sim screenshot: fox box starts **off the left edge** (negative `foxL`), pool disk sits **~90px right of feet**, bubble sits near the notch, wave arm paints over locked cards. Matches the table for 19.5:9 canvases.

## d) Root cause (one paragraph)

Thaloob, the paint pool, the speech bubble, and the carousel are four independent layouts that only loosely share the old Nabil 1280×720 numbers. On phone landscape, `DesignStage` **widens** the canvas above 1280 while `railLeft` stays **fixed at 372**, and the fox slot scales with that wider canvas (`350/1280 × W`), so the fox box grows until it touches the rail and — with `Clip.none` plus the wave pose — paints over the cards. At the same time `ThaloobHomeLayout` places the pool from artboard fractions and then seats the fox with an eye-tuned `_seatNudge`, so the feet pivot and the pool disk are not the same anchor (≈90 design-px apart on iPhone); the bubble is a third absolute position with no head anchor and no safe-area. There is no reserved “Thaloob zone,” no feet-anchored shared transform, and no left inset for the Dynamic Island — so the character drifts into the cards and the notch whenever the stage aspect leaves 16:9.

## Fix direction (Step 2)

Replace the independent `Positioned`s with a single `ThaloobStage` that owns a reserved left zone (`0.5 × height` + safe-left), fits the full visible art with `BoxFit.contain` on the **feet** anchor, parents the pool to that same feet point, anchors the bubble to `headAnchor`, and forces the carousel/dock to start at `zone.right`.

---

## Deliverable (after fix)

### Root cause
See §d above. Independent pool/fox/bubble/`railLeft=372` layouts + widened DesignStage canvas on 19.5:9 phones.

### What changed
| File | Change |
|---|---|
| `docs/thaloob_placement_diagnosis.md` | This diagnosis |
| `lib/character/thaloob/thaloob_controller.dart` | `visibleBounds` / `feetAnchor` / `headAnchor` |
| `lib/character/thaloob/code_thaloob_controller.dart` | Anchor impl + `setStageFit` |
| `lib/character/thaloob/thaloob_rig.dart` | `fitBounds` / `fitFeet` hero mapping |
| `lib/character/thaloob/thaloob_view.dart` | Uses `setStageFit` |
| `lib/character/thaloob/thaloob_stage.dart` | **New** — reserved zone, feet-anchored pool+fox+bubble |
| `lib/core/debug/debug_layout.dart` | **New** — `--dart-define=DEBUG_LAYOUT=true` overlay |
| `lib/features/home/home_screen.dart` | Zone-driven rail/dock; `ThaloobStage`; safe-inset |
| `lib/features/home/thaloob_home_layout.dart` | **Removed** (eye-tuned fractions) |
| `test/widget/thaloob_stage_test.dart` | 7 device sizes |
| `test/widget/home_screen_test.dart` | Pool/feet assertion |
| `test/golden/home_golden_test.dart` | 844×390 + 1024×768 (skipped until `--update-goldens`) |

### Tests
All `thaloob_stage_test` + `home_screen_test` cases pass (13).

### Sizes still imperfect
- Very short landscapes (`640×360`): zone is tight; fox scales down correctly but the bubble max-width is small.
- Android emulator screenshots were not captured in this pass (iOS sim only); re-run with an Android 20:9 AVD when available.
- Goldens are scaffolded but skipped until baselines are generated with `--update-goldens`.

---

## Deliverable — what shipped

### Root cause
See §d above. Independent Positioneds + width-scaled fox on a widened DesignStage canvas + fixed `railLeft=372` + no safe-area + eye-tuned seat nudge.

### Files touched
- `docs/thaloob_placement_diagnosis.md` — diagnosis
- `lib/character/thaloob/thaloob_controller.dart` — `visibleBounds` / `feetAnchor` / `headAnchor`
- `lib/character/thaloob/code_thaloob_controller.dart` — anchors + `setStageFit`
- `lib/character/thaloob/thaloob_rig.dart` — heroFit via `fitBounds`/`fitFeet`
- `lib/character/thaloob/thaloob_stage.dart` — **new** zone + feet-anchored pool/bubble
- `lib/core/debug/debug_layout.dart` — `--dart-define=DEBUG_LAYOUT=true`
- `lib/features/home/home_screen.dart` — zone / carousel split
- `test/widget/thaloob_stage_layout_test.dart` — 7 logical sizes
- `test/golden/thaloob_home_layout_golden_test.dart` — goldens (skipped until baselines)

### Debug
```bash
flutter run -d <device> --dart-define=DEBUG_LAYOUT=true
```

### Residual
- Golden PNGs not committed yet (`skip: true` until `--update-goldens`).
- Android emulator visual capture not done in this pass; 915×412 and 640×360 covered by widget tests.
