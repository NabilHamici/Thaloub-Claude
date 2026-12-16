# Thaloob rig spec (Claude reference → Flutter)

Reference: `thaloob_rig_core.js` (pure math). Live preview HTML from Claude (inline SVG parts).  
Flutter port: `lib/character/thaloob/thaloob_rig.dart` + `CodeThaloobController` / `ThaloobView`.

Built only from client `Fox_parts.svg` (FRONT) and `Fox34Side_parts.svg` (Q3-SIDE). Artwork untouched.

## Layers
Tail, Body, Head, Ear_Left, Ear_Right, Eyes, Mouth, Arm_{Left,Right}_{Upper,Lower,Hand}, Leg_{Left,Right}_{Upper,Lower,Foot}.  
**Left** = limb on **screen-right** in the front rest pose.

## Hierarchy
Root (feet) → Body → { Tail, Head → { Ears, Eyes, Mouth }, Arm Upper → Lower → Hand, Leg Upper → Lower → Foot }.

## Pivots (SVG units; preview px/unit = 2.35)

| Joint | Front | 3/4 side |
|---|---|---|
| Feet | 94, 150 | 108, 150 |
| Neck | 94.5, 48 | 105, 50 |
| Ear L / R | 103,15.5 / 79,24 | 111,15.5 / 92,24 |
| Tail | 76, 102 | 84, 103 |
| Shoulder L / R | 111,48 / 75,48.5 | 116,50.5 / 85,51.5 |
| Elbow L / R | 121,66 / 65.5,66 | 123,68.5 / 76,68 |
| Wrist L / R | 130,81 / 55,82 | 131,88 / 67,86 |
| Hip L / R | 99,104 / 89,104 | 106,105 / 98,105 |
| Knee L / R | 99,125 / 89,125 | 106,127 / 98.5,127 |
| Ankle L / R | 99.5,146 / 89,146 | 106,148 / 98.5,148 |

Eyes blink: scaleY about y=22. Mouth: scaleY about y=34 (front) / 38 (side).

## Arm convention
0 = hanging, 90 = horizontal outward, 180 = up. Reach = two-bone IK, elbow lowest/outward. Hand length beyond wrist = 12.

## Views
Front: idle, wave, talk, hmm, point, paint, giggle, cheer, jump, close reach.  
3/4 side (mirror scaleX −1 for left): run, stumble, far turn/reach.  
Swap ≈ 120 ms crossfade.

## Missing for final Rive
Eyelids/brows · mouth shapes · gesture hands mapped · brush/basket · back/pure side.
