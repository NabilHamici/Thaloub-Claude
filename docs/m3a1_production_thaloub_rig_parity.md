# M3-A.1 — Production Thaloub rig on Letter س intro

## Goal

Replace the compact Claude HTML `foxSVG` character in the Path 3 Letter س intro with the **production Thaloub SVG rig** used by Letter ر and the runner, while keeping the HTML timeline, scene paint, and navigation.

## Source of truth

| Concern | Source |
|---|---|
| Character appearance | Production rig: `lib/character/thaloob/` + `Fox_parts` SVGs via `ThaloobFlameComponent` |
| Animation timing / placement | Claude Letter س HTML (`docs/reference/thaloob_seen_intro.SOURCE.txt`) via `SeenAnimDriver` |
| Scene / letter / fish / UI | Existing `seen_paint.dart` / `seen_math.dart` (unchanged intent) |

The compact `foxSVG` is an **animation reference only**. It is not the production character.

## Which Thaloub rig was reused

**Shared production rig** (same as Letter ر intro and Thaloob Run):

- `ThaloobFlameComponent` (`lib/character/thaloob/thaloob_flame_component.dart`)
- `ThaloobScene` / pose tables (`thaloob_rig.dart`)
- SVG parts from `ThaloobAssets` / Fox_parts

**Not used:**

- Compact Canvas fox (`seen_fox.dart` — **deleted**)
- Static images / WebView / a second character system

Letter س hosts the same component instance as other Flame paths; pose math is driven by absolute timeline `t` with `tScale: 0` so gait cycles follow HTML time, not local clip clocks.

## Architecture

```
SeenClipGame
  └─ ThaloobFlameComponent          ← production art
  └─ _SeenWorldLayer → SeenScenePaint  ← letter, fish, rings, UI (no fox)

SeenAnimDriver.at(t, letter)        ← HTML fox(t,L) motion numbers only
SeenThaloobMap.at(t, originX)       ← maps driver → pose + world transform
```

Shared-rig extensions (Letter ر / runner unchanged when unused):

- `ThaloobScene.worldRotDeg` — whole-body rotation (leap flip)
- `ThaloobScene.visible` — hide before `t = 1.6`
- `ThaloobFlameComponent.setWorld(...)` extras for those fields + `lookX`
- `ensureReady()` before first sync so seeks / frame dumps never paint an empty rig

## Claude motion → production poses

| HTML segment (s) | Driver cues | Production pose |
|---|---|---|
| 0–1.6 | `vis = false` | hidden (`visible: false`) |
| 1.6–3.1 | run gait, x −140→880 | `run` |
| 3.1–3.7 | skid, arm out, rot settle | `stumble` (+ `k` envelope) |
| 3.7–5 | wave arm, bounce | `wave` |
| 5–7.4 | listen, look left, pulse bounce | `hmm` |
| 7.4–8.3 | run left (`dir −1`) | `run` (facing −1) |
| 8.3–9.5 | hop at splash | `jumpUp` |
| 9.5–10.2 | point / react to fish | `point` |
| 10.2–11.8 | dance + flip squash | `cheer` (+ `asx` from `sx`) |
| 11.8–12.0 | squash prep | `idle` |
| 12.0–12.75 | leap to tooth, 360° spin | `leap` + `worldRotDeg` |
| 12.75–14.4 | settle on letter | `hmm` |
| 14.4–15.5 | success cheer | `cheer` |

Placement mapping:

- `x/y/gy` → world `x/y` + airborne `jy = max(0, gy−y) + max(0, −by)`
- `f` → `u = groundU * (f / 1.35)` with `groundU = 1.55`
- `sx/sy` → `asx/asy` (negative `sx` flips facing)
- `rot` → `worldRotDeg`
- `px` → `lookX` (clamped)

## Animation differences (rig anatomy)

These are intentional adaptations, not omissions:

1. **Limb angles** — HTML drives continuous `aL/aR/lL/lR` on stick limbs. Production poses use discrete keyed arm/leg envelopes (`wave`, `run`, …). Segment choice matches intent; intra-pose cycles follow shared rig math at absolute `t`.
2. **Head / mouth / eye** — HTML `hr/mo/eye` map loosely via pose choice + `lookX`. Production face art (eyes, smile, ears) stays Fox_parts identity; no compact-fox redraw.
3. **Tail** — HTML wags a simple path; production bushy SVG tail uses existing rig tail motion for the active pose.
4. **Proportions** — Production Thaloub is taller / more detailed than the compact fox. Scale `groundU` keeps him readable next to the letter without matching HTML ellipse sizes.
5. **Leap spin** — HTML rotates the whole compact group; production uses `worldRotDeg` on the scene matrix so parts stay parented (no detach).

## Before / after visual evidence

Painted beats in `docs/m3a_frames/` (same timestamps as M3-A):

| Frame | Verification |
|---|---|
| `02_t2_2_fox_run_in.png` | Production orange fox mid-run under letter tooth |
| `03_t4_0_wave.png` | Same character waving (raised arm) |
| `05_t8_8_fish.png` | Cheer/jump near fish + water |
| `07_t12_4_leap.png` | Leap / flip onto letter with world rotation |
| `08_t14_6_success.png` | Cheer on letter + confetti + «ممتاز!» |

**Before (M3-A):** compact geometric Canvas fox (`seen_fox.dart`).  
**After (M3-A.1):** Fox_parts SVG Thaloub matching Letter ر identity.

Compare character face / colors / bushy yellow-tip tail against Letter ر intro — same rig.

## Gaps / unmapped fine motion

Reported rather than silently dropped:

- Per-frame HTML arm angle curves are approximated by pose envelopes (wave/cheer/point), not 1:1 stick-angle IK.
- Compact-fox cheek blush / mouth oval morph have no separate production controls beyond pose facial defaults.
- Tail tip phase from HTML `sin(t*3)` is not copied as an independent channel; pose tail motion is used instead.

Coarse beats (enter, skid, wave, listen, run left, hop, point, dance/flip, leap, settle, cheer) are all represented.

## Scene / navigation preserved

- Timeline `t = 0 … 15.5` unchanged
- Letter س stroke, fatha, rings, tokens, fish, water, splash, «سمكة», titles, particles, confetti
- Full-bleed camera / Path 3 → `SaClipScreen` / complete & home callbacks
- **No audio**

## Files changed (M3-A.1)

| Path | Change |
|---|---|
| `lib/engines/seen_clip/seen_fox.dart` | **Deleted** |
| `lib/engines/seen_clip/seen_anim_driver.dart` | **Added** — HTML motion only |
| `lib/engines/seen_clip/seen_thaloob_map.dart` | **Added** — pose / transform map |
| `lib/engines/seen_clip/seen_clip_game.dart` | Host production `ThaloobFlameComponent`; `_syncThaloob` |
| `lib/engines/seen_clip/seen_paint.dart` | Fox drawing removed |
| `lib/character/thaloob/thaloob_rig.dart` | `worldRotDeg`, `visible` |
| `lib/character/thaloob/thaloob_flame_component.dart` | `ensureReady`, `setWorld` extras |
| `test/unit/seen_clip_timeline_test.dart` | Asserts driver + map poses |
| `test/unit/m3a_seen_frames_test.dart` | Frames with production rig |
| `docs/m3a_frames/*.png` | Re-rendered |
| `docs/m3a1_production_thaloub_rig_parity.md` | This file |

## Tests performed

- `flutter test test/unit/seen_clip_timeline_test.dart`
- `flutter test test/unit/m3a_seen_frames_test.dart`
- `flutter test test/widget/sa_clip_path_test.dart`
- Letter ر intro / runner / adventure path regressions (`intro_scene*_sequence`, `ra_run_level`, `runner_audio`, `clip_intro_parity`, `adventure_path`, `ra_flame_host`)
- `flutter analyze` on `seen_clip` + thaloob — infos only (prefer_const); no errors

Confirmations:

- Letter ر character appearance path unchanged (shared rig defaults; Seen-only fields idle when unused)
- Runner still uses production Thaloub poses independently
- Path 3 opens and completes
- No `AudioManager` / synth introduced in Seen clip

## Simulator (M3-A.1)

iPhone 17 Pro, `--dart-define=SA_CLIP=1`. Shots: `docs/m3a_frames/sim/`.

| File | Result |
|---|---|
| `s01.png`–`s03.png` | Live timeline with **production** Thaloub (SVG Fox_parts), letter/fish/success beats. Full-bleed landscape. |
| `s04.png`–`s05.png` | After `t = 15.5`, completion returns to adventure path (Path 3 done). |

Timestamped painted beats remain authoritative in `docs/m3a_frames/01_…08_*.png`.
