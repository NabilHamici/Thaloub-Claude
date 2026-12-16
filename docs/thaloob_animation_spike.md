# Thaloob animation spike (Task 1)

**Date:** 2026-11-22  
**Scope:** Feasibility only — iOS simulator, client SVG pack under `assets/packs/fatha_1_0_0/art/thaloob/`. No redesign / recolor.  
**Tooling:** `flutter_svg` **2.2.3** (pinned) — needed to render Inkscape/Corel SVG paths with fills; CustomPainter would be a redraw.  
**Throwaway UI:** `lib/features/thaloob_spike/thaloob_spike_screen.dart`  
**Run:** `flutter run -d <ios-sim> --dart-define=THALOOB_SPIKE=1`  
**Screenshot:** `docs/thaloob_spike/ios_compare.png`

---

## 1. SVG inspection (every file)

### Body sheets (one assembled pose each — Inkscape layers)

| File | viewBox (approx) | Top-level layers (independent groups) |
|---|---|---|
| `FTH-01-THALOOB-BODY-FRONT.svg` | `0 0 143.76 150.10` | Tail, Arm_L/R Upper/Lower/Hand, Body, Leg_L/R Upper/Lower/Foot, Ear_L/R, Head, Eyes, Mouth |
| `…-BODY-SIDE.svg` | `0 0 138.56 152.31` | Same vocabulary |
| `…-BODY-BACK.svg` | `0 0 142.50 150.71` | Same (no Eyes/Mouth on back) |
| `…-BODY-Q3-SIDE.svg` | `0 0 142.05 151.92` | Same + Eyes/Mouth |
| `…-BODY-Q3-BACK.svg` | `0 0 144.22 151.92` | Same + Eyes/Mouth |

**Independent (good for a puppet):** Tail, Body, Head, Ear_Left/Right, Eyes, Mouth, Arm_*_Upper/Lower/Hand, Leg_*_Upper/Lower/Foot.

**Merged inside a layer (not separate joints):**  
- **Eyes** = many `Eyes_*` paths (sclera/iris/highlights of *one* open expression), not eyelid variants.  
- **Mouth** = many `Mouth_*` paths (lips/teeth/tongue of *one* smile), not alternate phonemes.  
- Hands/feet include digit subpaths inside the Hand/Foot layer.

**Fills:** flat hex colours (`#ff6844`, `#ffbd57`, `#2b2225`, …). **No** `linearGradient` / `radialGradient` in body SVGs. Soft shading is baked as separate filled paths.

**Offsets:** FRONT art sits toward the **right** of the viewBox (body cx ≈ 93, not centred).

### Face expression sheets (multi-emotion atlases)

| File | viewBox | Emotion groups |
|---|---|---|
| `FACE-FRONT.svg` | ~15k×10k | Happy, Sad, Amazed, Scared, Smirk, Eye Closed (+ Head/Ears/Eyes/Mouth per tile) |
| `FACE-SIDE.svg` | ~20k×12k | Closed Eye, Happy, Sad, Smirk, Scared, Amazed |
| `FACE-Q3-SIDE.svg` | ~20k×12k | same family |
| `FACE-Q3-BACK.svg` | ~20k×12k | same family |

**Different coordinate system** from body (~140 units vs ~15–20k). Cannot drop a face tile onto a body sheet without a scale/align remap.

### Hands sheet

`FTH-01-THALOOB-HANDS.svg` — gesture variants (Open, Palm, Pointing, Peace, Thumb, Push). Separate from body arm IK; useful for contact poses.

### Preview PNG

`FTH-01-THALOOB-PREVIEW.png` — 1000×682 composite of front / ¾ / side. Reference only.

---

## 2. Rendering proof (assembly vs PNG)

| Check | Result |
|---|---|
| Full FRONT SVG via `flutter_svg` | **Renders** on iOS simulator (minor console: unhandled `<metadata/>`) |
| Colours / outlines vs PNG | **Match** — same orange/cream/brown palette and line language |
| Proportions | **Match** the front pose on the PNG sheet |
| Gradients | N/A in SVG (flat fills); PNG soft glow is composite backdrop, not in body SVG |
| Layered puppet vs single SVG | **Visually same character** when all layers stacked with shared viewBox |

Extracted parts live in `assets/dev/thaloob_spike/front/*.svg` (dev-only; pack untouched).

---

## 3–4. Motion proof (code puppet on FRONT layers)

| Motion | Result | Notes |
|---|---|---|
| Idle breathing | **Works** | Whole-puppet scale + bob |
| Blink | **Works (approx)** | `scaleY` on Eyes layer — closes whites, not a true eyelid from sheet |
| Tail wag | **Works** | Rotate Tail about ~`(72,92)` |
| Ear twitch | **Works** | Rotate Ear_Left / Ear_Right about ear bases |
| Head turn L/R | **Partial** | Small idle head rotate works. True turn = **swap full body sheet** to Q3-SIDE / SIDE (and mirror). No per-part head yaw on FRONT alone |
| Mouth talk | **Partial** | Scale/opacity on Mouth (one smile). Real phonemes need FACE sheet mouths remapped |
| Reach (shoulder → tap) | **Partial** | Upper/lower/hand rotate as a **rigid chain** around shoulder — no elbow bend / forearm length IK |

**Frame time:** debug Impeller on iPhone 17 Pro sim; no stutter observed with one idle controller + blink + occasional reach. Not profiled in release. `<metadata/>` warning is harmless noise.

---

## 5. Clear answers

### Can we animate him well enough for the game with a code puppet?

**Yes for Home / idle / simple feedback** (breath, blink, ear, tail, giggle scale, crude reach, sheet-swap for look-left/right).  

**Not enough alone for full §7 gameplay** (run/jump cycles, squash-stretch, high-five with proper elbow, lip-sync from expression atlas) without either heavy engineering or a Rive (or similar) rig.

### Limits of code puppet

- No mesh deform / squash-stretch  
- Limb bending = 2–3 rigid segments; no skinning  
- Run/jump need either frame sheets (none provided) or a bone rig  
- Face atlas ≠ body space → expression swaps are a project by themselves  
- Pivot points are estimated (not authored in SVG)

### What Rive adds

- Named bones + IK for arms/legs  
- State machine for idle / talk / reach / cheer  
- Cleaner expression switching once face parts are remapped  
- Animator-owned timing curves

### What an animator needs from these SVGs

1. **One angle per artboard** with layers already named (keep current Inkscape names).  
2. **Explicit pivot / bone markers** (shoulder, elbow, wrist, hip, knee, ankle, neck, ear base, tail base).  
3. **Separate eyelid + mouth shape layers** (or export FACE tiles cropped + scaled to body).  
4. Confirm whether **Arm_Left/Right** naming is character-left or screen-left.  
5. Optional: export **brush / basket** props as separate layers (missing today on fox files).

---

## 6. Recommendation

**Code puppet now for Home / spike interactions; Rive later for adventure engines.**

- Immediate path: keep `flutter_svg` layer puppet (or a cleaned CustomPainter port) on Home.  
- Before Thaloob milestone for games: Rive spike — import FRONT parts, place pivots, one IK arm + idle SM.  
- Do **not** redraw the fox; do **not** treat FACE sheets as drop-in until scale remap is solved.

---

## Known spike gaps

- Elbow/wrist not independently hinged in reach demo  
- Blink is scale hack, not Closed Eye from FACE-FRONT  
- Side / ¾ views are full-sheet swaps, not blended turns  
- Pack SVGs still contain Corel `<metadata/>` (warning only)
