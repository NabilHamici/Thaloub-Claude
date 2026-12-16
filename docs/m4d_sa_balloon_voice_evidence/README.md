# M4-D — Letter س balloon game: the 18 voice recordings

## Recordings to events (`lib/engines/sa_balloons/sa_balloon_voice.dart`)

| # | File (`assets/GamePlay3/`) | Length | Trigger |
|---|---|---|---|
| 01 | SaBalloon01_Entrance.m4a | 3.24 s | Game start, during the flying entrance |
| 02 | SaBalloon02_Instruction_FindSeen.m4a | 3.41 s | The green سَ rises; he points at it |
| 03 | SaBalloon03_Swarm_PopForSeen.m4a | 4.46 s | The swarm rises, which waits for 02 to finish; he sweeps a paw over the balloons |
| 04 | SaBalloon04_Catch_Seen_1.m4a | 1.90 s | The child taps the 1st uncovered سَ (`yes`) |
| 05 | SaBalloon05_Catch_Seen_2.m4a | 1.56 s | The 2nd سَ is tapped (`clap`) |
| 06 | SaBalloon06_Catch_Seen_3.m4a | 2.99 s | The 3rd سَ is tapped (`balloonCheer`, a jump with fists up) |
| 07 | SaBalloon07_Hint_Seen_1.m4a | 2.00 s | Round 1 hint, 1st, 3rd, 5th… time (7 quiet seconds without a find) |
| 08 | SaBalloon08_Hint_Seen_2.m4a | 2.20 s | Round 1 hint, 2nd, 4th… time |
| 09 | SaBalloon09_Round1_Complete.m4a | 2.79 s | All three found (`celebrate`) |
| 10 | SaBalloon10_SayIt_Seen.m4a | 3.24 s | Repeat after me: he says it (`explain`), then a 3.2 s silent pause with `earListen` and the mic ring filling |
| 11 | SaBalloon11_Transition_Fly.m4a | 2.22 s | After round 1's pause; he flies to the next rooftop |
| 12 | SaBalloon12_WordIntro_Samaka.m4a | 2.90 s | The سمكة card rises; he points |
| 13 | SaBalloon13_Swarm_PopForSamaka.m4a | 3.82 s | The swarm rises, which waits for 12 to finish |
| 14 | SaBalloon14_Hint_Samaka.m4a | 2.56 s | Round 2 hint (the same file every time) |
| 15 | SaBalloon15_Catch_Samaka.m4a | 1.58 s | The child taps the uncovered fish (`balloonWow`: a double take, "!", a joyful hop) |
| 16 | SaBalloon16_Round2_Complete.m4a | 2.43 s | Right after 15 (`celebrate`) |
| 17 | SaBalloon17_SayIt_Samaka.m4a | 1.90 s | Repeat after me: سَمَكَة, then a 3.2 s pause |
| 18 | SaBalloon18_Celebration_Goodbye.m4a | 5.23 s | Finale: fireworks, `celebrate`, `goodbye`. The game completes once this line ends |

## Rules

**Voice playback**
- One voice at a time, played through the existing `AudioManager.playIntroVoice`; no second audio player was added.
- Lines that become due while one is playing wait in a queue, in order. Nothing is cut off.
- A line that is already playing or waiting is not added again. Every line except the hints plays at most once per game.
- Leaving the game stops the voice and clears the queue: the home button, closing the screen, or the app going to the background.
- Thaloub's jaw moves while a voice plays.

**When lines play**
- Lines that explain something (02, 12) hold back the next step (the swarm).
- Taps work as soon as the balloons arrive, even while 03 or 13 is still playing.
- A catch voice only plays after the child really taps an uncovered target.
- A catch during a hint is accepted at once on screen; its voice plays when the hint ends.
- The hint clock (7 s, unchanged) only runs while Thaloub is silent.

**Interaction**
- An uncovered target is no longer collected automatically. It pulses gently and waits for the child's tap. After 3 s Thaloub silently points at it.
- Wrong pops have no voice and no "nope". Thaloub follows them with his eyes and tilts his head, and after 4 wrong pops in a row he silently points the way.
- There is no failure state.
- The repeat-after-me pause is 3.2 s of silence after the line ends. After 1.2 s of the pause the child can tap the big letter, word or mic to move on.

**Sound effects**
- The project's only effects, `assets/audio/ui/placeholder_ui_*.wav`, are silent (−91 dB, 0.1 s), so no effects were added.
- The named `SaBalloonCue` hooks remain for future effects.

## Evidence

- `voiced_game_simulator.mp4`: iPhone 17 Pro simulator, `SA_BALLOON=1` and `SA_BALLOON_AUTOPLAY=1`, from launch back to the path. The simulator's screen recorder captures no sound.
- `simulator_voice_log.txt`: the game's own log from that run. Every file loads and plays to its end, with real playback 0.1–0.5 s longer than the file because of player start-up. No line starts before the previous one ends. Catch 04 waited for hint 07.
- `sim_*.png`: frames of each voiced moment.
- Autoplay taps through the same `tapAt` as a finger. It holds back at three points so that hints 07, 08 and 14 are heard, and about a third of its taps miss.
- **Not yet done:** play with a real finger and listen with real speakers.

## Pop sound and background music (follow-up)

- **Pop:** `assets/GamePlay3/floraphonic-balloon-pop-2-190091.mp3` (0.53 s) plays on every balloon the child pops.
  - It goes through `AudioManager.playBalloonPop()`, which rotates through a pool of 3 players, so rapid taps overlap instead of cutting each other off.
  - It is independent of the voice and music channels.
  - Catching a target is not a pop.
- **Music:** the same bed as Thaloub Run (`assets/GamePlay1/BackGroundMusic.m4a`, looping), started through the runner's existing `startRunnerMusic()`.
  - It pauses when the app goes to the background and resumes when it returns.
  - It stops when the child leaves or finishes.
  - The voices average 13–19 dB louder than the music, the same balance as in the runner.
- **Simulator check:** the app log shows the music started once (`runner music → assets/GamePlay1/BackGroundMusic.m4a`) and 27 pops, with no playback errors. The screen recording has no sound, so the sounds still need to be heard on a device.
