# M2-B — Step 1 Intro Visual Comparison

**Date:** 2026-11-26  
**Reference:** `assets/games/thaloob_run.html`  
**Native:** `lib/engines/clip/` + Claude SVG rig  
**Verdict:** Strong cinematic parity restored. **Not 100%** — see PARTIAL / gaps below.

## How frames were captured

| Source | Method | Path |
|--------|--------|------|
| Native scene paint | `flutter test test/widget/m2b_intro_frames_test.dart` (Cairo loaded; Thaloub as pose marker circle) | `docs/m2b_frames/native/t_*s.png` |
| HTML reference | Browser `__t.seek(t)` + screenshots | `docs/m2b_frames/html/` (subset) |
| iPhone 17 Pro sim | `flutter run --dart-define=RA_CLIP=1` live play | `docs/m2b_frames/sim/boot.png` (+ timed samples) |

Native harness frames paint letter/fruit/UI/shapes/camera without the SVG puppet (orange marker stands in). Simulator frames include the full Claude rig.

## Timestamp checklist

| t (s) | Shot | Native frame | HTML frame | Notes |
|------:|------|--------------|------------|-------|
| 0.5 | 1 | `native/t_0_50s.png` | `html/t_0_50s.png` | Stroke dash mid-reveal; shapes popping; floor wash |
| 1.3 | 1 | `native/t_1_30s.png` | `html/t_1_30s.png` | Fill spring + fatha + sparks + burst timing |
| 2.0 | 1 | `native/t_2_00s.png` | — | Title chip `حَرْفُ الرَّاء` in; Thaloub approaching |
| 3.3 | 1 | `native/t_3_30s.png` | — | Land squash / boing beat |
| 3.7 | 1 | `native/t_3_70s.png` | — | Wave pose window |
| 5.4 | 2 | `native/t_5_40s.png` | `html/t_5_40s.png` | ~1.3× cam; letter pulse; waves/token |
| 6.2 | 2 | `native/t_6_20s.png` | — | Second letter VO / ring |
| 7.0 | 2 | `native/t_7_00s.png` | — | Third pulse |
| 8.55 | 3 | `native/t_8_55s.png` | — | Fruit drop / pop |
| 9.1 | 3 | `native/t_9_10s.png` | — | Word spring / wipe start |
| 9.5 | 3 | `native/t_9_50s.png` | `html/t_9_50s.png` | Pomegranate + `رُ` / `مّانة` + hlBar |
| 10.5 | 3 | `native/t_10_50s.png` | — | Giggle / word ring |
| 11.6 | 4 | `native/t_11_60s.png` | — | Cut stinger + letter relocate |
| 12.0 | 4 | `native/t_12_00s.png` | — | Cap + mic entrance |
| 14.4 | 4 | `native/t_14_40s.png` | — | Cheer / confetti / check |
| 15.6 | 4 | `native/t_15_60s.png` | — | Final stinger handoff |

### Paired examples

**t = 1.3s (letter fill)**  
- HTML: `docs/m2b_frames/html/t_1_30s.png`  
- Native: `docs/m2b_frames/native/t_1_30s.png`  
Letter path, 6-layer extrude, fatha, shadow, yellow blob, and studio shapes match closely.

**t = 5.4s (shot 2 zoom)**  
- HTML: `docs/m2b_frames/html/t_5_40s.png`  
- Native: `docs/m2b_frames/native/t_5_40s.png`  
Camera tight on letter; fox enters frame; pulse sparks present.

**t = 9.5s (pomegranate + word)**  
- HTML: `docs/m2b_frames/html/t_9_50s.png`  
- Native: `docs/m2b_frames/native/t_9_50s.png`  
Full fruit artwork + split Arabic word + highlight bar. HTML still has Thaloub SVG; native harness uses marker (sim has full rig).

**Simulator live (late shot 4)**  
- `docs/m2b_frames/sim/boot.png` — cheer pose, letter on right lavender blob, confetti, `ممتاز!`, mic→check. Confirms responsive stage + full puppet on device.

## Features restored

### Animation foundation / camera
- `ClipE` (`lin`/`in`/`out`/`io`/`back`), `seg`, `spring`, `bump`
- Shot 1–4 camera (`ClipCam`) under shared transform with letter/fruit/waves/particles/Thaloub
- 1280×720 `FixedResolutionViewport` + `GameDesignStage` unchanged

### Letter رَ
- PathMetrics stroke dash reveal (not opacity fade)
- Six-layer `#5326B5` extrude + main stroke + highlight
- Fill spring, shadow, fatha spring, pulse bumps, rings, sparkles
- Shot 4 relocate / scale / cheer wobble; hidden in shot 3

### Pomegranate + word
- Full SVG-equivalent fruit paths; drop, squash/stretch, wobble, shadow
- Separate `رُ` + `مّانة` with spring + clip wipe + hlBar + word ring
- RTL `TextPainter` (Cairo + Arabic fallbacks)

### Speech / title UI
- Title chip enter (`back`) / exit
- Sound waves + speech token `رَ`
- Caps `دَوْرُكَ الآن!` → `ممتاز!`
- Mic, progress arc, mic→check

### Thaloub
- Existing Claude SVG rig retained
- HTML `rigCue` poses/timings; run dust puffs; camera-coupled world scale via `CamWorld`

### Studio atmosphere
- Floor ellipse wash
- All **14** SH shapes (kinds/colours/parallax/spin/spring bob)
- Shot hero blobs (position/radius/colour)

### Particles / transitions
- Burst dots, confetti rects, gravity, rotation
- Mid-cut colour stingers at 5.0 / 8.2 / 11.6 + final sting

### Audio timing
- EV table times preserved; mapped to `PackAudio` / `UiSfx`
- Verified on simulator logs (letsStart → ltrRa pulses → word → turn → cheer giggle → final whoosh)

## Features still different (PARTIAL)

| Item | Status | Detail |
|------|--------|--------|
| Word width measure | PARTIAL | HTML measures glyph widths live (`WR.w1/w2`); native uses HTML defaults 150/380 |
| Speech-token `y` for text | PARTIAL | SVG text baseline vs Flutter top-left layout may sit a few px off |
| Chime / WebAudio tones | DIFFERENT (documented) | No pack chime assets; soft `UiSfx` substitutes — see gaps |
| Cheer VO | PARTIAL | HTML chime chord; native `uiGiggle` + confetti (no isolated cheer sting) |
| Dust randomness | MATCHED intent | Same rule; RNG differs frame-to-frame |
| HTML seek vs native seek | PARTIAL | Native `seek()` skips particle history / prior bursts |
| Side letterbox on phone | MATCHED | Dark pillars from contain-fit stage (HTML also letterboxes) |

## Unavailable / substituted assets

| HTML cue | Native mapping | Gap |
|----------|----------------|-----|
| `SFX.whoosh` | `UiSfx.uiGo` | Placeholder WAV, not HTML whoosh synth |
| `chime([...])` | `UiSfx.uiPop` / `uiGiggle` | No verified chime pack files |
| Mic dual `tone()` | `PackAudio.turn` | VO substituted for synth tones |
| Cheer chime @ 14.4 | `UiSfx.uiGiggle` | No dedicated cheer sting |
| Final whoosh | `UiSfx.uiGo` | Same placeholder |

Do **not** treat these as verified ear matches until pack approval (AudioManager already marks packs UNVERIFIED).

## Timing differences

- Event fire times match `kClipEvents` / HTML `EV` (± one frame).
- Final sting duration ~0.75s then `onComplete` (HTML ~0.75s to run handoff / complete).
- `reduceMotion` slows dt ×0.85 when enabled (tests).

## Test results

```
flutter test \
  test/unit/clip_intro_parity_test.dart \
  test/unit/ra_run_level_test.dart \
  test/widget/m2b_intro_frames_test.dart \
  test/widget/game_viewport_test.dart \
  test/widget/ra_flame_host_test.dart
→ All tests passed (16)
```

`dart analyze lib/engines/clip` → infos only (prefer_const).

## Simulator verification

- Device: **iPhone 17 Pro** simulator  
- Command: `flutter run -d <udid> --dart-define=RA_CLIP=1`  
- Observed full intro with SVG Thaloub, letter craft, confetti, captions, mic→check (`docs/m2b_frames/sim/boot.png`)  
- AudioManager log sequence matched EV order (letsStart → ltrRa × pulses → wordRasama → turn → giggle → uiGo)  
- Start gate `هَيّا نَبْدَأ` confirmed (`docs/m2b_frames/sim/live_start.png`)  
- Responsive contain-fit letterboxing preserved  
- Note: HTML paired set is a **subset** (0.5 / 1.3 / 5.4 / 9.5); remaining HTML timestamps can be scrubbed via `window.__t.seek(t)` against the same native set

## Scope confirmation

- Step 1 only — Step 2 runner visuals untouched  
- HTML reference not modified  
- No WebView  
- Offline pack/UI audio only  

**Stop:** M2-B complete for review. Do not start M2-C without approval.
