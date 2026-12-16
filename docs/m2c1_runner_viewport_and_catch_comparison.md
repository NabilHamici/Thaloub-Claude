# M2-C.1 — Runner Viewport + Letter-Catch Comparison

**Date:** 2026-11-26  
**Reference:** `assets/games/thaloob_run.html`  
**Native:** `RaRunnerScreen`, `GameDesignStage`, `ThaloobRunGame`

## 1. Viewport width — root cause

| Layer | Before M2-C.1 | Problem |
|-------|---------------|---------|
| `RaRunnerScreen` | No `SafeArea`; Scaffold `#150C33` | Notch / landscape insets ignored; dark pillars outside the stage |
| `GameDesignStage` | Default letterbox `#150C33` | On phones wider than 16:9, dark side bands read as **cropping**, not intentional contain-fit |
| Flame `FixedResolutionViewport` | Correct 1280×720 top-left | Not the bug — world already full design size |
| Physics / foxX / level | Unchanged | Not used to “hide” a viewport bug |

HTML `fit()` is `scale(min(innerWidth/1280, innerHeight/720))` — same contain-fit math as `GameDesignStage` + `FittedBox`. Side bands are expected on wide phones; they must **match the scene**, not look like clipped black bars.

### Fix (mirrors M2-B.1 Step 1)

```
SafeArea → jungle sky bleed wash → GameDesignStage(letterboxColor: transparent) → GameWidget
```

- Full 1280×720 composition stays visible (no cover-crop, no stretch).
- Side bands continue the runner `#gsky` greens so letterboxing is environment-consistent.
- Step 1 clip viewport left unchanged.

### Verification

| Check | Result |
|-------|--------|
| `visibleWorldRect` = 1280×720 origin (0,0) | Pass (`game_viewport_test`) |
| Wide phone + side insets (874×402, pad 59) | Pass; transparent letterbox |
| Short 16:9 (640×360) | Pass |
| iPhone 17 Pro sim | `docs/m2c1_frames/sim/iphone17pro_viewport.png` — green jungle side bleed, not dark crop pillars |

---

## 2. Letter-catch animation — HTML source of truth

There is **no separate Thaloub “catch pose”** in the HTML. On orb collect (`hypot < 120`):

1. `emit(...)` — purple/gold particles at orb  
2. `slotFly(x, y, idx)` — white `.fly` card with `ر` flies to HUD slot (650 ms, `cubic-bezier(.5,0,.3,1)`); slot gets `.full` + `nodepop` on finish  
3. `say_ra()` / `speak(CFG.target, 900)` — speech bubble  
4. `cloudBurst()` — `#burst` overlay (`bIn` 1.9s) + 18 green `.leaf` particles  
5. `G.freeze = 1.7`, `G.inv = max(inv, 2)` — run target speed capped at **0.3**  
6. Rig pose stays **`run`** with `tScale = 0.35 + 0.75 * spMul` (slows with freeze)

`@keyframes bIn` (1.9s): scale `.1→1.12→1` / rotate `-12°→3°→0` / hold / scale to `.2` + fade out.

### Native port

| Piece | Implementation |
|-------|----------------|
| `cloudBurst` | `burstT` + `burstAnim()` + white cloud SVG petals + gold/pink `ر` |
| Burst leaves | `_CatchLeaf` × 18 (ease-out radial) |
| `slotFly` | `_SlotFly` 0.65s; **slot fills only on complete** |
| Freeze slowdown | Existing `freeze=1.7` → spMul toward 0.3 |
| Character | Remains `run` (HTML SoT); no invented grab pose |
| Overlap | Restart burst; one fly per slot index |
| Stuck pose | Impossible — no catch pose; freeze always counts down |

Deferred to **M2-D** (unchanged scope): glass HUD polish, CTA sheen, finish confetti, run dust.

---

## 3. Frame checklist

### Viewport

| Moment | Native evidence |
|--------|-----------------|
| Countdown / start | Sim + prior `m2c_frames` |
| Normal run | Environment bands match sky |
| Mid-scroll | Same contain-fit stage |

### Letter catching

| Moment | Native | Notes |
|--------|--------|-------|
| Before collect | `m2c1_frames/native/01_before_collect.png` | Orb + platform |
| Contact | `02_contact.png` | Collision moment |
| Main catch (burst) | `03_main_burst.png` | Cloud + ر letters |
| Slot fly | `04_slot_fly.png` | Flying card mid-path |
| Return to run | `05_return_run.png` | After freeze |

HTML references: warp to orb + collect via `__t` / live play; compare burst + fly timing to CSS `bIn` / `.fly`.

---

## 4. Tests

| Suite | Result |
|-------|--------|
| `flutter analyze` (runner screen + game) | Pass (info-only) |
| `test/unit/letter_catch_test.dart` | Pass — burst envelope, fly→slot, 3× collect, resume run |
| `test/widget/game_viewport_test.dart` | Pass — SafeArea, insets, two aspect ratios |
| Clip intro parity | Pass (Step 1 unchanged) |
| Adventure audio session | Pass (unchanged) |

---

## 5. Files changed

- `lib/features/ra_run/ra_runner_screen.dart` — SafeArea + jungle bleed + transparent letterbox  
- `lib/engines/thaloob_run/thaloob_run_game.dart` — `cloudBurst` / `slotFly` / catch FX update + HUD draw  
- `test/unit/letter_catch_test.dart`  
- `test/widget/game_viewport_test.dart`  
- `test/widget/m2c1_catch_frames_test.dart`  
- `docs/m2c1_runner_viewport_and_catch_comparison.md`  
- `docs/m2c1_frames/`

## 6. Remaining gaps

- Burst letter typography / drop-shadow vs HTML CSS filter — close, not pixel-identical.  
- Slot `nodepop` spring scale — slot fills; spring pop chrome is M2-D HUD.  
- Exact CSS cubic-bezier sampling for fly — approximated with power ease.  
- Do **not** start M2-D without review.
