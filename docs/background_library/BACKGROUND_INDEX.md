# Background library, steps 1–7

These are the empty environments of every completed step, with no characters, letters, gameplay objects, equipment or UI.

## How they were made
Every image is a **clean render from layers**, not a screenshot.
- `test/capture/background_library_test.dart` calls only each game's own environment painters, in the game's own layer order, with the same parameters the game uses.
- Everything else (Thaloub, letters, bubbles, balloons, cubes, fruit, carts, boards, the paint pot, the letter machine, effects, HUD) is simply never drawn.
- No game code was changed, and nothing was cropped or painted over.

Re-render any time with:

```
BG_OUT=docs/background_library flutter test test/capture/background_library_test.dart
```

The test is skipped in a normal `flutter test` run.

## Formats
Each environment comes in two compositions:

| Variant | Size | Aspect | Composition |
|---|---|---|---|
| `<name>.png` | 3840×2160 | 16:9 (1.78) | The games' 1280×720 design stage, at 3× |
| `<name>_wide.png` | 3913×1800 | 2.17 | iPhone 17 Pro landscape (the 1565×720 world the phone shows), at 2.5× |

All animated details (clouds, lanterns, water, gears, aurora…) are frozen at one moment (t = 10 s; t = 8 s for the runner).

## Index

| Step | Game | File (16:9, and `_wide` for 2.17) | Type | Description |
|---|---|---|---|---|
| 1 | إِسْمَعْ رَ (رَ listening clip) | `step_01/intro_background.png` | Intro (the step has no gameplay) | A warm cream-to-peach radial wash with a soft floor glow and the clip's floating confetti shapes (circles, rings, stars, crosses, triangles, squiggles) |
| 2 | لُعْبَة رَ (Thaloub Run) | `step_02/gameplay_background_forest_day.png` | Gameplay | Morning forest: canopy with hanging vines, round trees, a frog on a log, a turquoise stream lane with lily pads, fireflies and drifting leaves |
| 2 | لُعْبَة رَ | `step_02/gameplay_background_paper_notebook.png` | Gameplay | The notebook-paper section of the run: ruled lines, a pink margin, pastel doodles, a bush row at the bottom |
| 2 | لُعْبَة رَ | `step_02/gameplay_background_forest_sunset.png` | Gameplay | The same forest after the paper section, under the orange sunset sky |
| 3 | إِسْمَعْ سَ (سَ listening clip) | `step_03/intro_background.png` | Intro (the step has no gameplay) | A bright sky with sun and clouds, lilac hills, a sandy bank with grass tufts, and the pond with reeds and lily pads |
| 4 | لُعْبَة سَ (Lantern Rooftops at Dusk) | `step_04/intro_and_gameplay_background_rooftop_terrace.png` | Intro + gameplay | Dusk sky with crescent moon, the far city of domes and minarets, the near rooftops, and a tiled terrace with plants and a lantern string (where the intro happens and each flight starts) |
| 4 | لُعْبَة سَ | `step_04/gameplay_background_flight_between_rooftops.png` | Gameplay | Mid-flight over the city: the skyline, with the next lantern-lit terrace arriving |
| 5 | إِسْمَعْ مَ (the Sleeping Letter Machine) | `step_05/intro_background_room_asleep.png` | Intro (the step has no gameplay) | The machine room before it wakes: indigo wall panels, portholes, copper pipes with a gauge, hanging lamps with light cones, the closed gate, the conveyor belt and the wooden floor |
| 5 | إِسْمَعْ مَ | `step_05/intro_background_room_awake_gate_open.png` | Intro (finale state) | The same room with the machine's glow up and the gate open, light pouring through |
| 6 | لُعْبَة مَ (the Letter Factory) | `step_06/gameplay_background_cube_hall.png` | Gameplay | Cube hall, teal: arched sunrise windows, giant hazy gears, glass tubes with glowing bubbles, bubbling vats and gauges, stamping presses and robot arms, ceiling rail with outlets, hanging lamps, a conveyor floor with a safety stripe |
| 6 | لُعْبَة مَ | `step_06/gameplay_background_fruit_hall.png` | Gameplay | Fruit hall: the same architecture in dusky rose and violet with golden liquid |
| 7 | لُعْبَة التَّمْييز (Thaloub's magic painting) | `step_07/intro_and_gameplay_background_workshop.png` | Intro + gameplay | The magical artist's workshop: a dusk-purple starry wall, ceiling beams, a giant palette, shelves of glowing paint jars, giant brushes in a crock, a paper-star mobile, the arched window onto an aurora sky with floating islands, light rays with dust, three coloured lanterns, a plank floor with a splattered rug, and a paint tube and tins in the foreground |

**Totals:** 12 distinct environments × 2 compositions = 24 PNG files.

## Notes
- **Shared environments.** Steps 1, 3 and 5 are listening intros with no gameplay of their own (their games are steps 2, 4 and 6). Steps 4 and 7 tell their intro in the same environment as their gameplay, so one file covers both.
- **What was deliberately left out:**

  | Step | Left out |
  |---|---|
  | 1 | Thaloub, the letter, cards, sound rings |
  | 2 | Coins, orbs, obstacles, platforms, signs, the finish gate, the letter ribbon |
  | 3 | The letter and its shadow, fish, splashes |
  | 4 | Balloons, targets, Thaloub's balloon bunch and the tie-post |
  | 5 | The letter machine, crate, letter, banana, steam puffs |
  | 6 | Items, parachutes, the cart and cargo, counter panel, gear iris |
  | 7 | The painting board, paint pot, bubbles, stars and buttons |

- **Kept because they belong to the environment.** The frog, logs and fireflies in step 2 are drawn by the runner's own `scenery()`/`fireflies()` environment painters, as ambient decoration rather than gameplay.
- **Step 4 never shows open sky alone.** The rooftops repeat closer together than one screen width, so the next terrace is always somewhere in view.
