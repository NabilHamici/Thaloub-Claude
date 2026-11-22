# Thaloob asset inventory — `~/Desktop/File 2`

> Read-only audit. Nothing was modified, moved, copied, or deleted.  
> Context: `OSRATOUNA PROJECT CONTEXT.md` §7 / §7.1 (states + reach/high-five) and §5 (naming).  
> **Do not redesign Thaloob.** Inventory only.

**Source:** `/Users/mostarlens/Desktop/File 2`  
**Total files:** 13 (9 SVG character/expression, 1 hand SVG, 2 prop SVG, 1 PNG preview)

---

## 1. Every file

| File | Type | Size | Dimensions / viewBox | Role |
|---|---|---|---|---|
| `full body/Fox_parts.svg` | svg | 45.6 KB | ~143.8 × 150.1 mm; viewBox `0 0 143.76 150.10` | Full body **front**, layered parts |
| `full body/FoxSide_parts.svg` | svg | 49.9 KB | ~138.6 × 152.3 mm; viewBox `0 0 138.56 152.31` | Full body **side** |
| `full body/FoxBack_parts.svg` | svg | 25.4 KB | ~142.5 × 150.7 mm; viewBox `0 0 142.50 150.71` | Full body **back** |
| `full body/Fox34Side_parts.svg` | svg | 44.5 KB | ~142.1 × 151.9 mm; viewBox `0 0 142.05 151.92` | Full body **¾ side** |
| `full body/Fox34Back_parts.svg` | svg | 33.5 KB | ~144.2 × 151.9 mm; viewBox `0 0 144.22 151.92` | Full body **¾ back** |
| `expressions/Front.svg` | svg | 84.5 KB | 166.7 × 118.5 mm; viewBox `0 0 15228.72 10824.43` | Head expression sheet (front) |
| `expressions/Side.svg` | svg | 87.7 KB | 190.6 × 119.4 mm; viewBox `0 0 20354.08 12750.46` | Head expression sheet (side) |
| `expressions/34Side.svg` | svg | 87.5 KB | 196.8 × 118.4 mm; viewBox `0 0 20416.67 12285.79` | Head expression sheet (¾ side) |
| `expressions/34Back.svg` | svg | 44.8 KB | 193.9 × 118.1 mm; viewBox `0 0 20632.85 12569.27` | Head expression sheet (¾ back) |
| `Hand.svg` | svg | 25.3 KB | 40.4 × 100.6 mm; viewBox `0 0 854.3 2125.44` | Hand gesture variants (not full body) |
| `Bike.svg` | svg | 153 KB | 153.5 × 112.5 mm; viewBox `0 0 12061.82 8843.82` | **Prop** (bike), not Thaloob |
| `Car.svg` | svg | 135 KB | 404.4 × 405.7 mm; viewBox `0 0 41266.07 41406.23` | **Prop** (car), not Thaloob |
| `Preview.png` | png | 299 KB | **1000 × 682** RGBA | Composite preview of the set |

### Count per pose (full body)

| Angle / pose folder | Count | Files |
|---|---|---|
| Front | 1 | `Fox_parts.svg` |
| Side | 1 | `FoxSide_parts.svg` |
| Back | 1 | `FoxBack_parts.svg` |
| ¾ side | 1 | `Fox34Side_parts.svg` |
| ¾ back | 1 | `Fox34Back_parts.svg` |
| **Total full-body base poses** | **5** | — |

These are **rigged part sheets** (one static assembled pose each), not animation frame sequences.

### Expression sheets — emotion groups present

Inkscape/Corel labels show these emotions on the sheets (each sheet packs multiple mouths/eyes for that angle):

| Sheet | Emotions / eye states labeled |
|---|---|
| `Front.svg` | Happy, Sad, Amazed, Scared, Smirk, Eye Closed |
| `Side.svg` | Happy, Sad, Amazed, Scared, Smirk, Closed Eye |
| `34Side.svg` | Happy, Sad, Amazed, Scared, Smirk, Closed Eye |
| `34Back.svg` | Happy, Sad, Amazed, Scared, Smirk, Closed Eye |

---

## 2. SVG layer / group names (character)

### Full-body part vocabulary (consistent across angles)

| Region | Typical group / label names |
|---|---|
| **Body** | `Body`, `Body_Outline`, `Body_Fill`, `Body_Belly` (front/side/¾; not all on back) |
| **Head** | `Head`, `Head_Outline` / `Head_1`…, `Head_Fill`, `Head_Cheek_Left`, `Head_Cheek_Right` |
| **Ears** | `Ear_Left` / `Ear_Right` (+ `_1`…`_4`, Outline/Fill) |
| **Eyes** | `Eyes`, numbered subpaths (`Eyes_9_1`…), or structured `Eyes_Eyebrow`, `Eyes_Eyelid`, `Eyes_Sclera`, `Eyes_Iris`, `Eyes_Pupil`, `Eyes_Highlight` (clearest on `Fox34Back_parts`) |
| **Mouth** | `Mouth`, many `Mouth_*` variants |
| **Arms / hands** | `Arm_Left/Right_Upper`, `_Lower`, `_Hand` (+ Outline/Fill; hand digits `Arm_*_Hand_1`…`_7` on several angles) |
| **Legs / feet** | `Leg_Left/Right_Upper`, `_Lower`, `_Foot` (+ toe parts `_1`…`_4`) |
| **Tail** | `Tail`, `Tail_Outline`, `Tail_Fill`, `Tail_Tip_Outline`, `Tail_Tip_Fill` |
| **Props (in these SVGs)** | **None** on fox files (no brush/basket). Bike/Car are separate files. |

### `Hand.svg` gesture layers (`data-name`)

`Bottom Open`, `Top Open`, `Top Palm`, `Bottom Palm`, `Top Pointing`, `Bottom Pointing`, `Top Peace`, `Bottom Peace`, `Top Thumb`, `Bottom Thumb`, `Outer Push`, `Inner Push`  
(Also Corel `Layer 1`.) Useful for **point / wave / high-five contact** shapes, separate from body arm IK.

### Props

- `Bike.svg` — mostly opaque Corel numeric IDs; one main layer.  
- `Car.svg` — richly named (`Near_Wheels`, `Car_Body_Fill`, seats, grille, etc.).  
Neither is a Thaloob body part; treat as optional scene props (not MVP-required by §7).

---

## 3. Map to §7 states and §7.1 reaction

| Thaloob state (§7) | What exists | Gap |
|---|---|---|
| **idle** | Front (and side) full-body parts + Happy/neutral mouth | Need subtle idle motion (breath/blink) — not drawn as frames |
| **enter** | No dedicated enter pose/sequence | Missing; animate from off-screen using side/front rig |
| **wave** | Arm parts + `Hand.svg` Open/Peace/Thumb | No waved pose; animator must swing arm + swap hand |
| **talk** | Many `Mouth_*` variants on body + expression sheets | No phoneme mouth chart labeled; animator picks talk cycle |
| **run** | Side / ¾ side full body with separate legs/arms | **No run cycle frames**; must keyframe in Rive/Flame |
| **jump** | Same base meshes | **No jump pose**; squash/stretch + airborne keys needed |
| **stumble** | — | **Missing** (no lean/recoil art) |
| **cheer** | Happy mouths; arms can raise via rig | No dedicated cheer pose |
| **hmm** | Smirk / Sad / head tilt via rig | No labeled “hmm” / tilt pose |
| **point** | `Hand.svg` **Top/Bottom Pointing**; arm stretch via upper/lower | Good hand shapes; still need arm aim |
| **paint** | — | **No brush/paint prop** in File 2; only audio `Qalem` in Baby |
| **giggle** | Happy + Closed Eye possible | No giggle-specific art |

### §7.1 reach / high-five (arm & front paw)

| Need | Status |
|---|---|
| Turn body / face left–right | Side + front + ¾ meshes exist → face-toward-target possible with angle swap or mirror |
| Extend front paw / arm toward target | `Arm_*_Upper` / `_Lower` / `_Hand` present on front, side, ¾, back |
| Contact / high-five hand shape | `Arm_*_Hand_*` digit groups + `Hand.svg` Palm / Open / Push |
| Jump-to-reach when target high | No jump art; motion only |
| Stretch arm toward angle + squash | Requires rig; meshes support it |

**Verdict for 7.1:** Part set is **adequate to rig** a reach/high-five (especially front + side). Missing are motion keys, not the paw geometry.

---

## 4. Missing poses / parts & inconsistencies

### Missing for MVP states

- Dedicated **enter, jump, stumble, cheer, paint, giggle** art or frame strips.  
- **Brush / basket / paint** props (controller has `setProp`).  
- Pre-built **run cycle** or **idle blink** frame sets.  
- Labeled **phoneme mouths** (A/E/O/rest) — only emotion mouths.  
- True **back-facing run** usable in runner without ¾ workaround (back exists but runner is usually side).

### Inconsistencies

1. **Scale / viewBox systems differ:** full-body parts use ~140-unit viewBoxes (mm-like); expression sheets use **15k–20k** Corel viewBoxes. Cannot drop expression SVG onto body SVG without a scale remap.  
2. **Naming drift:** `Eye Closed` vs `Closed Eye`; `Fox_parts` vs `FoxSide_parts` prefix style; expression `data-name` duplicates with numeric suffixes (`Mouth_19_1_30`…).  
3. **Eye structure uneven:** `Fox34Back` has clean Iris/Pupil/Highlight groups; front/side eyes are flatter path piles (`Eyes_9_1`…). Look-at (§7) is harder on some angles.  
4. **Arm completeness:** `FoxBack_parts` has simpler hands (outline/fill) vs digit-split hands on front/¾.  
5. **Colour:** fox fills cluster around orange `#FF6844`, cream belly, dark outline `#2B2225` / `#483F48` — appears consistent, but expression sheets embed colours differently (CSS classes vs inline). Spot-check after import.  
6. **Bike/Car** naming/scale unrelated to fox; do not mix into `FTH-01-THALOOB` without a props folder.  
7. Filename uses **Fox_*** while product name is **Thaloob** — rename only on copy into the pack (policy §5).

---

## 5. Recommendation: **Rive rig from SVG parts** (preferred)

Aligned with context §7 preferred path: import parts → one state machine → `FTH-01-THALOOB.riv`.

| | **Rive (recommended)** | Flame sprite/frame fallback |
|---|---|---|
| Fit to assets | Parts already split (body, limbs, tail, mouth packs) — ideal for bones/constraints | Would need exported PNG frame sheets per state; File 2 has **no** frame strips |
| File-count / size | ~5 body SVGs + 4 expression SVGs + Hand → **one** `.riv` in pack (~expect hundreds of KB–low MB after cleanup) | Dozens of PNGs @ 2–3× for retina; larger APK; many files to version |
| §7.1 reach | Bone IK / stretch toward live target | Hard: many pre-baked angles or procedural transforms on static sprites |
| Animator still must | Import/clean layers, unify scale, build bones, mouth/eye switches, state machine for all §7 states, export `.riv` | Draw or render every frame of run/jump/stumble/cheer; re-export on any art tweak |
| Code | Against `ThaloobController` only | Same controller; swap renderer until `.riv` exists |

**Fallback (allowed):** Flame can show **static** front/side SVG (or rasterized) poses behind the same controller for M3 demos, then replace with Rive without engine changes.

**Props:** keep `Bike.svg` / `Car.svg` out of the character `.riv` unless art direction explicitly needs them for meaning payoff; store as `FTH-01-PROP-*` if used.

---

## 6. Naming map (proposal only — do not rename sources)

| Original | Proposed under `assets/packs/fatha_1_0_0/art/thaloob/` (or `/rive/` after authoring) |
|---|---|
| `full body/Fox_parts.svg` | `FTH-01-THALOOB-BODY-FRONT.svg` |
| `full body/FoxSide_parts.svg` | `FTH-01-THALOOB-BODY-SIDE.svg` |
| `full body/FoxBack_parts.svg` | `FTH-01-THALOOB-BODY-BACK.svg` |
| `full body/Fox34Side_parts.svg` | `FTH-01-THALOOB-BODY-Q3-SIDE.svg` |
| `full body/Fox34Back_parts.svg` | `FTH-01-THALOOB-BODY-Q3-BACK.svg` |
| `expressions/Front.svg` | `FTH-01-THALOOB-FACE-FRONT.svg` |
| `expressions/Side.svg` | `FTH-01-THALOOB-FACE-SIDE.svg` |
| `expressions/34Side.svg` | `FTH-01-THALOOB-FACE-Q3-SIDE.svg` |
| `expressions/34Back.svg` | `FTH-01-THALOOB-FACE-Q3-BACK.svg` |
| `Hand.svg` | `FTH-01-THALOOB-HANDS.svg` |
| `Preview.png` | `FTH-01-THALOOB-PREVIEW.png` (reference only) |
| `Bike.svg` / `Car.svg` | `FTH-01-PROP-BIKE.svg` / `FTH-01-PROP-CAR.svg` (optional) |
| *(animator deliverable)* | `FTH-01-THALOOB.riv` |
