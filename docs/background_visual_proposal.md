# Gameplay backgrounds — visual improvement proposal

For the client and the illustrator. Stage 6, 2026-12-14. Inspired by the
level of polish of premium children's apps (e.g. Lingokids) as a quality
bar only: no assets, layouts, characters or levels are copied (PDF p11:
"we do not want a Lingokids copy"). Thaloub's rig, animations and the
nine-step journey stay as approved.

## 1. What the current backgrounds look like (from the evidence frames)

| Step | Background today | Main issue |
|---|---|---|
| 2 Runner | Code-drawn notebook / forest strips | Flat, little depth; fine readability |
| 4 Balloons | Code-drawn dusk rooftops, lanterns | Pleasant palette; skyline detail is uniform across the screen |
| 6 Factory | Code-drawn hall: repeated arched windows, pipes, machines, conveyor | Very busy everywhere, including behind the falling cubes; repeated pattern feels mechanical; two palettes (blue / purple) |
| 7 Paint | Illustrated studio: shelves, jars, palette, arched window | Charming, but dense shelves on the left compete with Thaloub |
| 8 Bridge | Painted pond image (`join_pond_bg.jpg`) | Semi-realistic painterly style |
| 9 Trail | Painterly fantasy valley (`trail_valley_bg.jpg` + layers) | Realistic, dark, high-detail painting; clashes with the flat cartoon Thaloub |
| 1, 3, 5 Intros | Code-drawn stages | Simple; consistent with each other |

**The core problem is not one scene: there is no shared art direction.**
Steps move between flat vector (2, 4, 6), illustrated interior (7) and
near-photographic painting (8, 9). Thaloub is a flat, bright vector
character, so he "floats" on the painterly scenes and gets lost in the busy
ones.

## 2. Target look — principles

1. **One style for all nine steps**: flat vector shapes with soft gradients
   and gentle texture, matching Thaloub's line weight and rounded forms.
2. **Three depth layers per scene**: far (sky, soft silhouettes, low
   contrast), middle (the world's identity: rooftops, factory, studio,
   pond, valley), near (frame elements at the edges). Slow parallax only
   where the camera already moves (runner, balloon flight, factory cart).
3. **A calm play zone**: the area where letters, bubbles, cubes, stones
   and the word appear is low-detail and low-contrast; detail lives at the
   edges. Letters must always be the most contrasted thing on screen.
4. **Letter colours are reserved**: the background never uses the letter
   hues (رَ purple `#9A6BFF`, سَ green `#22D3A0`, مَ orange `#FFA33F`) in or
   near the play zone; scenes use a separate, harmonised palette per world.
5. **Light and mood per world**, one dominant hue each: dusk rooftops
   (warm violet), factory (teal-steel, one palette), studio (warm cream),
   pond (morning blue-green), valley (bright meadow at noon, not dark).
6. **Small ambient life**: a few looping details per scene (clouds,
   lantern flicker, steam, water shimmer, fireflies), never in the play
   zone, paused under reduce-motion.
7. **Clean reading moments** (PDF p27: "when the word itself is the target,
   clean the background and raise contrast"): steps 8–9 and the independent
   reading dim/blur the scene behind the word.

## 3. Per-step direction

| Step | Proposal |
|---|---|
| 1, 3, 5 intros | Keep; repaint in the shared style so the series feels like one world |
| 2 Runner | Notebook world as layered paper-cut hills; clear lane; star trail pops |
| 4 Balloons | Keep the dusk rooftops; fewer, larger roof shapes; soft-focus far city; calm sky behind the balloon swarm |
| 6 Factory | One palette; fewer, bigger machines at the edges; plain warm wall behind the falling cubes; conveyor kept |
| 7 Paint | Keep the studio idea; simplify the left shelves into a few large shapes; lighter window |
| 8 Bridge | Repaint the pond in flat vector (same composition: banks, water, stones) |
| 9 Trail | Repaint the valley bright and flat (monuments, magic circle, path), keeping the story beats (monuments wake, circle lights) |

## 4. Production and integration

- **Deliverable per world** (illustrator): layered SVG or PNG at 2732×1536
  (iPad Pro landscape) with a marked play-zone safe area and phone crop
  guides (19.5:9 and 4:3), plus a palette sheet.
- **Integration** (developer): the content pack already selects a skin per
  activity (`skins`, `docs/engine_architecture.md`); extend a skin with its
  layer assets so a background change is a data change, not engine code.
  Layers are listed in the asset manifest with checksums and approval
  status.
- **Order**: 9 and 8 first (largest style clash), then 6, 7, 4, 2, intros.
- **Acceptance per world**: letters pass a contrast check against the play
  zone; Thaloub readable on every frame; 60 fps on the device matrix
  (PERF-01); client sign-off on a still and a 10-second capture.

## 5. Not in this proposal

No change to Thaloub, gameplay, recordings or the step order. No assets
from other apps. No artwork was created in Stage 6; this is a brief for an
illustrator, pending client approval.
