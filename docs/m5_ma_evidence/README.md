# M5 — Letter مَ: intro (step 5) and factory game (step 6)

## Reference

`assets/Screen Recording 2026-12-09 at 4.42.46 PM.mov` (135 s, landscape, no audio). Sheets are in `reference/`: one frame per second, plus detail of the tutorial, a catch and a wrong catch.

- **Intro (0–28 s):** two characters and a big letter, a "say it" mic, the example word appearing with its picture, then a cheer.
- **Factory (30–131 s):** a cart on a conveyor, pushed from behind by a worker. A tutorial hand appears (around 38–41 s) to show how to move it. The world scrolls past, and items float down on parachutes. Targets caught in the cart sparkle and fill a hanging counter (0/2 → 2/2); decoys get a grimace.
  - Stages: letter → sun → sandwich, with a dark machine passage between them.
  - Finale: 3D confetti, then back to the path.

## Step 5 — "The Sleeping Letter Machine" (`lib/engines/ma_intro/`)

1. Thaloub tiptoes in (sneak gait). A giant machine is snoring: steam puffs, "z"s, a breathing body. He makes a "shh" gesture to the child.
2. He knocks three times, and the machine jolts awake with its gauge eyes. He leaps back startled ("!"), then laughs.
3. He presses the red button. Lights chase, gears spin and a crate rides the conveyor. The crate opens and a big orange «م» rises.
4. A fatha shoots out of the chimney, arcs over and lands on the letter's loop. A flash makes it «مَ».
5. Three lever pulls: each one brings the stamp press down, the letter squashes, a ring pulses, and one «مَ» plays. Each pull is acted differently: a nod, wide eyes, then fists up with a jump.
6. A banana flies out of the chimney. He catches it, holds it and sniffs it, and the card «مَوْزَة» springs in with an orange «مَ».
7. Repeat-after-me: he cups his ear while a mic ring fills during a 3.2 s silent pause. After 1.2 s the child can tap to move on.
8. The back gate opens with light pouring through. He waves, skips to the gate, the screen fades, and the path marks step 5 done.

## Step 6 — "The Letter Factory" (`lib/engines/ma_factory/`)

**Control:** the child presses and holds anywhere to make Thaloub push the cart, and releases to stop. A quick tap gives a short nudge.

**Items:**
- They drop by parachute from ceiling outlets ahead of the cart.
- A target landing in the cart sparkles, rings, gets a happy face from Thaloub, and fills a slot on the hanging panel.
- A wrong item bounces out with a puff, and Thaloub makes a surprised face, then a silly one. There is no penalty. A gentle voice line plays at most once every 6 s.
- Missed items land on the floor and vanish; more keep coming even if the cart never moves.

**Stages:**
- **Stage 1 (cube hall):** catch 3 «مَ» cubes among «رَ» and «سَ» cubes, the two sounds the child already knows.
- **Gear-iris passage**, then **stage 2 (fruit hall):** catch 3 bananas (مَوْزَة) among an apple, a carrot and a cupcake. The decoys are pictures only, with no words.

**Ending:** «مَوْزَة» repeat-after-me (3.2 s pause), then cubes and bananas rain down with confetti. Thaloub celebrates, waves goodbye, and the path marks step 6 done.

**Hints:** after 8 s without a catch while the child isn't pushing, Thaloub points at the nearest target, the hold-hand shows, and the hint line plays.

**Thaloub:**
- Pushes the cart on the conveyor gait, with his feet matched to the floor speed.
- Keeps his paw on the handle (IK aim).
- Points (`balloonPoint`), and uses `hello`, `celebrate`, `explain`, `earListen` and `goodbye`.

**World:** parallax layers.
- Arched windows with a sunrise and drifting clouds (0.12).
- Giant hazy gears (0.25).
- Glass tubes with glowing bubbles running through them, bubbling vats and wobbling gauges (0.5).
- Bobbing stamp presses and a waving robot arm (0.8).
- A moving conveyor floor with a safety stripe, ceiling outlets that puff, and swaying foreground lamps (1.15).
- Cube hall: cool teal and lavender. Fruit hall: dusky rose. Both keep the orange of مَ standing out.

## Voice architecture

- `lib/engines/common/voice_line_director.dart`: one line at a time, queued, never cut off or duplicated. It plays on the existing `AudioManager` voice channel.
- `lib/engines/ma_common/ma_voice.dart`: `MaIntroVoice` (9 slots) and `MaFactoryVoice` (18 slots), all under `assets/GamePlay4/`.
  - Until a file is listed in `kMaRecorded`, its slot waits silently for its planned length, and Thaloub's jaw stays closed.
  - Both games already play and pace exactly as they will with voice.
- Music: the Thaloub Run bed plays under the factory (at 0.45, ducking to 0.22 under speech and during repeat-after-me).

## Sound effects

33 bundled Freesound CC0 effects in `assets/audio/ma_sfx/`. Each file's source page, download URL, author, licence, edit and use are listed in `assets/audio/ma_sfx/CREDITS.md`.

- `lib/core/audio/sfx_bank.dart`: a reusable mixer with a 6-player one-shot pool, named looping beds that glide between levels, ducking, game-clock delays, pause and resume, and dispose.
- `lib/engines/ma_common/ma_sfx.dart`: the catalogue, with every file's mix level.
- `lib/engines/ma_intro/ma_intro_sound.dart` and `lib/engines/ma_factory/ma_factory_sound.dart`: which effect plays on which beat.
- Factory: four quiet ambience loops (room tone, gears, conveyor, hum) and the cart's wheels, whose level follows the cart's speed. A soft press thump plays when an on-screen press reaches the bottom. Steam plays now and then, never while a line plays. One effect per `MaFactoryCue`.
- Intro:
  - footsteps on Thaloub's real foot plants;
  - a snore loop until he knocks three times;
  - the wake-up;
  - the button, which brings in the gears and conveyor beds;
  - the crate's slide and opening, the letter rising, and the fatha flying and landing;
  - each lever pull and stamp;
  - the banana popping out of the chimney and being caught;
  - the gate opening, with every bed fading along with the picture.

## Sound evidence (`sfx/`)

- `ma_intro_with_sound_simulator.mp4` and `ma_factory_with_sound_simulator.mp4`: iPhone 17 Pro simulator runs, with the simulator's real audio output captured. The Mac's output was routed through BlackHole for the take, then restored to the speakers.
  - The voice slots are still silent, because no recordings exist yet.
  - The opening seconds of the intro take are the path screen's own sounds.
  - The audio and video were started separately, so sync may be off by up to about 0.3 s.
- `*_simulator_sfx_log.txt`: the app's log from those runs. Each effect is listed with its volume and game time, plus each loop starting and fading out. There are no playback errors.
- `*_captured_audio_waveform.png`: the captured audio.
- `test/unit/ma_sfx_test.dart` (automated) checks:
  - every file is bundled, declared and credited as CC0;
  - the mixer's fade, duck, dedupe, delay, mute and dispose rules;
  - each intro beat sounds on its own frame;
  - every factory event has its effect;
  - the cart's wheels follow its speed;
  - a quieter music level never carries over to the runner;
  - everything is released on exit.

## Evidence

- `ma_intro_simulator.mp4` and `ma_factory_simulator.mp4`: iPhone 17 Pro simulator, launched from the path with `MA_INTRO=1` and `MA_FACTORY=1` (plus `MA_FACTORY_AUTOPLAY=1`). Both return to the path. `path_progress_after_intro_and_factory.png` shows the counter at 5 after the intro and 6 after the factory.
- `sim_*.png`, `sim_*_contact_sheet.png`, `intro_story/`, `factory_story/`: frames.
- **Factory autopilot:** there is no tap tooling here, so the autopilot holds and releases through the same `press` / `release` code a finger uses. It waits long enough for a hint in each stage, and it misjudges once per stage, so a wrong cube and a wrong fruit both bounce out. A real finger was not tested.

## Voice recordings, two-way controls, steady background (`voice/`)

- **Recordings:** 26 of the 27 planned recordings are in `assets/GamePlay4/` and play at their moments (`kMaRecorded` in `lib/engines/ma_common/ma_voice.dart`).
  - Each slot's length is the file's measured duration.
  - `MaFactory06_CatchCube_3.m4a` was not delivered, so its slot stays a silent 1.6 s placeholder until the file is added.
  - `MaFactory05_CatchCube_2.m4a` is byte-identical to `MaFactory04_CatchCube_1.m4a`.
- **Controls:** hold left of the cart (the left half of the screen) to push it left, or right to push it right. Release to stop. A tap nudges the cart. Sliding the finger across the cart switches direction. With several fingers, the newest one wins. End walls bound the hall.
- **Background:** each moving part's animation now follows time and its own fixed identity, not its screen position. Before, the vats, gauges, robot arms, presses and lamps raced and shook whenever the cart moved.
- `ma_intro_voices_simulator.mp4` and `ma_factory_voices_both_directions_simulator.mp4`: iPhone 17 Pro simulator, with the simulator's real audio captured through BlackHole. The factory run uses the autopilot, which presses and releases left and right through the same `press`, `steer` and `release` code a finger uses.
- `ma_*_simulator_log.txt`: the app logs from those runs. Every line ends with "finished after N ms" from the player's own completion event, within about 90 ms of the file's length. None needed the safety timer.
- `jitter_before_left_after_right_consecutive_frames.png`: six consecutive frames before the fix (left) and after (right).
- `after_fix_moving_right_and_left_consecutive_frames.png`: consecutive frames while the cart moves each way.
- **Tests:** `test/unit/ma_voice_integration_test.dart`, `test/unit/ma_factory_controls_test.dart` and `test/widget/ma_factory_touch_test.dart`. The widget test uses real Flutter touch gestures on the real `GameWidget`.
- **Not tested here:** a real finger on a real device.
