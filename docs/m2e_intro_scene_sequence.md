# M2-E — Step 1 letter ر intro (scenes 1–3)

Audio-driven replacement for the old ~16 s fixed HTML timeline (which played through in a few seconds on device and did not use the GamePlay1 lines).

M2-E.1 changed three timings. Scene 1 voice starts when the wave starts, not during the walk. The letter pulse is the HTML `bump`, not a sine. Scene changes use the HTML colour-band wipe, not a sideways pan. See `docs/m2e1_intro_timing_and_animation_comparison.md`.

Scene 4 is implemented in M2-E.2. After the scene 3 hold, the same colour-band wipe continues into your-turn, one more رَ, the success beat, and an exit wipe. `onComplete` fires only after that exit wipe. See `docs/m2e2_scene4_completion_comparison.md`.

The runner and the Adventure Path opening bed are unchanged.

## State machine

`IntroPhase` in `lib/engines/clip/ra_clip_game.dart`.

| Phase | What you see | What advances it |
|---|---|---|
| `scene1Walk` | Thaloub runs in from the right. Letter is hidden. No voice. Opening colour-band wipe plays during the first 0.72 s. | Walk ease-out, **2.6 s** |
| `scene1Present` | He has stopped and is waving. ر is on screen. `ThisIsLetterRA.m4a` starts on this pose. | Voice **finished** and at least **1.35 s** of this pose |
| `slideTo2` | HTML colour-band wipe, 0.72 s. No voice. Picture swaps while the bands cover the stage. | Wipe timer |
| `scene2Says` | Large **رَ**, Thaloub talking | `SaysRA.m4a` completion |
| `scene2Gap` | Same picture, short breath (**0.32 s**) | Timer, and no clip still playing |
| `scene2Letter` | رَ uses the HTML `bump` once per play | One `LetterRA.m4a`. Repeats until 3 completions |
| `slideTo3` | Same colour-band wipe. No voice. | Wipe timer |
| `scene3Enter` | Pointing board eases in (**0.55 s**). No voice yet. | Timer |
| `scene3Voice` | Board + **رَسَمَ**, Thaloub pointing | `JustLikeRacama.m4a` completion |
| `scene3Hold` | Same picture, **1.0 s** | Then the wipe into scene 4 |

Rules that are enforced in code:

- A slide never starts while a voice future is still open.
- The next clip is requested only after the previous future completes (or fails).
- `voiceBusy` blocks a second `playIntroVoice` on the same channel.
- `start()` returns immediately if the intro already started, so a rebuild does not replay scene 1.
- A thrown or missing clip is caught. Scene 1 still finishes its walk and present hold, then slides. The intro cannot sit forever on a dead player.
- Muted playback waits the measured duration instead of skipping the beat.

`LetterRA` is requested three times. The log in tests is exactly:

`ThisIsLetterRA` → `SaysRA` → `LetterRA` × 3 → `JustLikeRacama`

## Audio

Measured with `afinfo`. Files are bundled (`pubspec.yaml` → `assets/GamePlay1/`) and played offline through `AudioManager.playIntroVoice` on the existing voice player. No second audio stack. Adventure `playAdventureOpenOnce` is untouched.

| File | Path | Duration |
|---|---|---|
| This is the letter RA | `assets/GamePlay1/ThisIsLetterRA.m4a` | 1.748 s (fallback 1748 ms) |
| The letter RA says RA | `assets/GamePlay1/SaysRA.m4a` | 2.601 s (afinfo 2.601333 s, fallback 2601 ms) |
| RA (the sound alone) | `assets/GamePlay1/LetterRA.m4a` | 1.001 s (afinfo 1.001333 s, fallback 1001 ms) |
| Example word | `assets/GamePlay1/JustLikeRacama.m4a` | 2.068 s (fallback 2068 ms) |

`ThisIsLetterRA` starts on the first frame of the walk, not after he stops. Because the clip is shorter than the entrance, he still finishes the walk, waves, and holds the letter for 1.35 s before the slide. The recording is not cut.

`SaysRA` starts only after the slide into scene 2 has finished. Each `LetterRA` starts only after the previous one and the 0.32 s gap. `JustLikeRacama` starts only after the board has finished entering.

Completion is `onPlayerComplete`, with a fallback timer of duration + 500 ms so a stuck player cannot wedge the phase. Tests replace I/O with `AudioManager.debugVoicePlayHook`.

## Visuals

Same Claude SVG Thaloub (`ThaloobFlameComponent`), same cream studio, same path-drawn ر for scene 1.

- Scene 1: letter at 38% of `worldWidth`, Thaloub rests at 70% (he walks in from past the right edge).
- Scene 2: large Cairo **رَ** on a gold disc at 42% width. Pulse is a slow sine; it speeds up during each `LetterRA`.
- Scene 3: wood pointing-board, word **رَسَمَ** (RTL, harakat, Cairo). No pomegranate, no «ROMANA», no «مّانة» / «رُ» split. Thaloub stands at 74% and points toward the board.
- Slides move the outgoing picture off the left and the incoming picture (with Thaloub) in from the right. Background stays put.
- Home is a drawn house, inset in world space, not a glyph.

The old pomegranate / ROMANA card (`fruitAndWord`) is no longer used by the live director. It remains only for the legacy `seek()` frame dump.

## Frames

Wide stage 1560×720, `docs/m2e_frames/`.

| File | Moment |
|---|---|
| `01_scene1_entrance.png` | Walking in, letter still hidden |
| `02_scene1_letter_wave.png` | Stopped, wave, ر on screen |
| `03_slide_1_to_2.png` | Mid slide |
| `04_scene2_says_ra.png` | رَ during SaysRA |
| `05_scene2_letter_1.png` | LetterRA, first pass |
| `06_scene2_letter_2.png` | Second pass |
| `07_scene2_letter_3.png` | Third pass |
| `08_slide_2_to_3.png` | Mid slide into the example |
| `09_scene3_rasama.png` | Board and رَسَمَ |

The three LetterRA frames share one composition; the pulse phase differs. They are not three different layouts.

## Tests

- `test/unit/intro_scene_sequence_test.dart` — order, exactly three `LetterRA` plays in scene 2, no overlap, no slide during an open clip, scene 3 is still holding 0.2 s after its line, a thrown clip does not freeze scene 1.
- `test/unit/intro_scene4_sequence_test.dart` — scene 4 order, shared pulse, success hold, exit wipe, failure recovery.
- `test/unit/m2e_intro_frames_test.dart` — the frames above.
- `test/unit/clip_intro_parity_test.dart` and `shotOf` — legacy timeline helpers kept for the old seek dump. The live `update()` no longer follows that clock.
- Adventure-open session tests still pass.

## Not in this stage

- Microphone input and speech recognition. The scene 4 mic is a drawing. See `docs/m2e2_scene4_completion_comparison.md`.
- Runner world, runner gameplay, Adventure Path bed.
- WebView. No version bump.

## Limits

- Voice durations are the file lengths above. Pacing longer than the clip comes from the walk, the present hold, the gaps, and the slides — not from stretching the audio.
- If the voice player never emits completion, the phase moves on after duration + 500 ms.
- Scene 3 holds for 1.0 s, then scene 4 runs. The path step completes only after the exit wipe. Home still leaves without completing the step.
