# M4-C — Step 4: Letter س balloon game, "Lantern Rooftops at Dusk"

Path step 4 (`SaBalloonScreen` → `SaBalloonGame`). Native Flutter + Flame,
offline, landscape, no WebView, no new dependencies. Thaloub is the same
redesigned actor as in Steps 1–3.

## Reference analysis

Source: `assets/Screen Recording 2026-12-09 at 2.39.19 PM.mov`. It is 122 s long, a landscape game recorded rotated, with no audio track. The sheets in `reference/` show one frame per second, plus 5 fps detail of the swarm entry and the first catch.

| Time | What happens |
|---|---|
| 0–3 s | The character (a panda with a cape) flies left to right over city rooftops while the camera follows, then the camera tilts up into the sky. |
| 4–7 s | The target ("c") whooshes in on a cloud trail and hangs centre stage, so the child sees what to look for. |
| 7.8–8.4 s | About 40 animal-shaped balloons surge up from below and bury the target. |
| 8–37 s | The child taps balloons, which burst. When the balloon hiding a "c" bursts, the "c" sparkles and is caught automatically: the screen dims, it zooms into a big circle in the centre, then flies into a 3-slot pill at the top. This repeats three times. |
| 42–54 s | The balloons leave and the "c" is shown alone with a mic button ("say it"). |
| 55–59 s | Fly-over transition. |
| 60–113 s | Word round: two words with the letter (car, cat). Same swarm, same pop-to-reveal, a 2-slot pill, then "say it". |
| 114–121 s | The panda lands on a rooftop and confetti fills the screen. |

## What was kept

- A flying entrance.
- The target is shown first, then a swarm hides it.
- A tap pops the front balloon.
- Uncovering a target catches it automatically. A visible target can also be tapped directly, which is kinder to small fingers.
- The screen dims and the catch zooms to the centre, then into a pill slot.
- At round end the balloons fly away and a "say it" mic moment follows, with no speech recognition.
- A flight transition, then a word round, then a landing and a celebration.

## The world

An old Arabic-style city at the blue hour, painted in code in parallax layers (`sa_balloon_world.dart`):

- **Sky:** violet to apricot, with twinkling stars, a crescent moon with a halo, and thin sunset-lit clouds.
- **Far layer:** domes and a minaret (moves at 0.15 of the camera's speed).
- **Middle layer:** houses with arched windows that warm on and off (0.4).
- **Near layer:** rooftops the balloons rise from behind (0.7).
- **Foreground:** Thaloub's terrace (1.0), with an arched back parapet, a carved frieze, a rug, potted plants, a tie post and a swaying string of paper lanterns.

Balloons are glossy warm colours (coral, yellow, sky blue, pink, lilac, orange). Green is used only for س.

## Sequence (about 55 s with auto-taps)

1. **Fly-in:** the camera glides over the rooftops while Thaloub floats in hanging from three balloons (`balloonFly`). He lands on his terrace, ties the balloons to the post and waves (`hello`).
2. **Show:** a glowing green سَ token rises from behind the domes. Thaloub points at it (`balloonPoint`).
3. **Swarm:** about 30 balloons surge up into a jittered grid over the sky. Each of the 3 tokens is covered by 3 balloons that travel with it.
4. **Play:** a tap pops the front-most balloon. It bursts into shards with a ring and a falling string, and the neighbours are pushed away. Half of the popped swarm balloons are replaced from below 2.5 s later. Thaloub looks at each tap.
   - When the last cover over a token pops, the token sparkles and is caught 0.3 s later.
   - Catch: the screen dims, the token zooms into a mint circle with orbiting stars, then shrinks into its slot.
   - Thaloub reacts with `yes` / `clap`.
   - Hint: after 7 s without progress, the next target glints, its covers wobble, and Thaloub points (`balloonPoint`).
5. **Round clear:** Thaloub celebrates (`celebrate`), the balloons fly away, then «سَ» is shown big with the mic ring for 2.6 s while he cups his ear (`earListen`).
6. **Transition:** he unties the bunch and flies to the next rooftop while the city pans.
7. **Word round:** a سمكة card (the fish from Step 3, with a green س) is shown, hidden, uncovered, caught, then "say it".
8. **Finale:** confetti and fireworks, then `celebrate` and `goodbye`. The game pops `true`, and the path marks step 4 complete (counter 3 → 4, see `path_progress_3_to_4.png`).

## Audio hooks (no sound is played)

`SaBalloonCue` values, emitted through `SaBalloonGame.onAudioCue` (the screen currently only logs them):

- `entrance`, `instruction`, `swarmIn`, `balloonPop`
- `targetRevealed`, `targetCaught`, `slotFilled`
- `hint`, `roundComplete`, `sayIt`
- `transition`, `wordIntro`, `celebration`, `complete`

## Verification

- `balloon_game_simulator.mp4` and `sim_*.png`: iPhone 17 Pro simulator, built with `SA_BALLOON=1` (the path opens at step 4 and launches it) and `SA_BALLOON_AUTOPLAY=1`.
  - No tap tooling is installed here, so autoplay taps through the same `tapAt` a finger uses: mostly the covers of the next target, and sometimes a random balloon.
  - A real finger was not tested.
- `story/*.png`: 18 beats rendered by `test/unit/sa_balloon_story_frames_test.dart`.
