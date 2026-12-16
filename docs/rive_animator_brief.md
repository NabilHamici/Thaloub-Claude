# Rive animator brief — Thaloob (one page)

**Decision:** Claude’s code-driven hierarchical SVG rig on Home now; **Rive later** for adventure engines. Same `ThaloobController` contract either way.

**SoT math:** `docs/reference/thaloob_rig_core.js` → Flutter `lib/character/thaloob/thaloob_rig.dart`. Spec: `docs/reference/thaloob_rig_spec.md`.

## Source art (do not redraw)

| Sheet | Use |
|---|---|
| `FTH-01-THALOOB-BODY-FRONT.svg` (`Fox_parts`) | Front idle / wave / talk / … |
| `FTH-01-THALOOB-BODY-Q3-SIDE.svg` (`Fox34Side_parts`) | Run / stumble / far look (mirror for left) |
| FACE / HANDS sheets | Expression + gesture atlases — remap later |
| Dev extracts | `assets/dev/thaloob_spike/{front,side}/*.svg` |

## Naming

`Tail` · `Body` · `Head` · `Ear_Left` · `Ear_Right` · `Eyes` · `Mouth` · `Arm_Left|Right_Upper|Lower|Hand` · `Leg_Left|Right_Upper|Lower|Foot`  

**Left** = limb on **screen-right** in the front rest pose (Claude convention).

## Hierarchy + pivots (SVG units; px/unit preview = 2.35)

Root (feet) → Body → { Tail, Head → Ears/Eyes/Mouth, Arm U→L→Hand, Leg U→L→Foot }.

| Joint | Front | ¾ side |
|---|---|---|
| Feet | 94, 150 | 108, 150 |
| Neck | 94.5, 48 | 105, 50 |
| Ear L / R | 103,15.5 / 79,24 | 111,15.5 / 92,24 |
| Tail | 76, 102 | 84, 103 |
| Shoulder L / R | 111,48 / 75,48.5 | 116,50.5 / 85,51.5 |
| Elbow L / R | 121,66 / 65.5,66 | 123,68.5 / 76,68 |
| Wrist L / R | 130,81 / 55,82 | 131,88 / 67,86 |
| Hip / Knee / Ankle L·R | see `thaloob_rig_spec.md` | same |

Arm: 0 = hang, 90 = out, 180 = up. Reach = two-bone IK, elbow lowest/outward. Hand beyond wrist = 12.

## State machine (§7)

`idle` · `enter` · `wave` · `talk` · `run` · `jump` · `stumble` · `cheer` · `hmm` · `point` · `paint` · `giggle`

Front for most; side for run/stumble/far turn. Crossfade ≈ 120 ms.

## Rive inputs

| Input | Type | Maps to |
|---|---|---|
| `state` | Enum | `ThaloobState` |
| `lookX` / `lookY` | −1‥1 | `lookAt` |
| `reachX` / `reachY` / `reachT` | Number | IK target + blend |
| `prop` | Enum | brush / basket / none |
| Triggers | `contact`, `landed`, `finished` | `ThaloobEvent` |

## Missing art for final Rive

1. Eyelids + brows (blink squashes whole Eyes today)  
2. Mouth shapes open / O / happy  
3. Gesture hands from HANDS sheet mapped  
4. Brush + basket props  
5. Back + pure side not rigged  

Export as `assets/packs/fatha_1_0_0/rive/FTH-01-THALOOB.riv`. Engines keep talking only to `ThaloobController`.
