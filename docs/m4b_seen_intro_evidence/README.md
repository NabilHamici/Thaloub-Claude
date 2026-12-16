# M4-B — Letter س intro: "The letter that lives in the pond"

Path step 3 (`SaClipScreen` → `SeenClipGame`). Native Flutter + Flame, offline,
no WebView. Thaloub is the redesigned actor (`lib/character/thaloub_actor/`),
the same rig, gait, jump physics and performance library used in the Letter ر
intro and Thaloub Run.

## Concept

س has three teeth, and the lesson has three «سَ» repetitions, so each tooth
gets one sound. The letter is a vector shape (not a font glyph), so its parts
can act. The teeth are real platforms that spring under Thaloub's feet, and
the bowl is a halfpipe he rides.

## Scene sequence (driven by beats, not a fixed clock)

| # | Beat | What the child sees | Audio |
|---|---|---|---|
| 1 | Opening | Thaloub runs in from the left toward a pond. Behind his back, three green humps glide through the water. He stops at the edge and peers in (curious face, sniffing); bubbles boil. | none |
| 2 | Reveal | The green س bursts out of the pond with a splash, arcs over his head while he ducks (surprised, paws up, "!"), and lands at centre stage with squash and wobbling teeth. Water rains on him. The fatha then springs onto the letter. | UI pop (existing placeholder) |
| 3 | Soaked | He whirls round, droops, does a wet-dog shake that throws droplets, laughs it off (blush), notices the child and does the big wave (`cue('wave')`). | none |
| 4 | Present | Title pill «حَرْفُ السِّين». He turns to the letter, open paw, then back to the child. His jaw follows the voice. | ThisIsLetterSA |
| 5 | Explain | Gestures between the letter and the child; letter pulse and ring on the final «سَ». | LetterSaSaysSA (pulse at 2.02 s) |
| 6 | Tooth 1 (right) | Sizes it up, rubs his paws, heroic leap onto the right tooth, teeters with windmilling arms, finds his balance. The tooth dips, then glows gold. | LetterSA #1 starts on touch-down |
| 7 | Tooth 2 | Neat hop left, one paw thrown up, sparkles. | LetterSA #2 on touch-down |
| 8 | Tooth 3 | Bigger bounce, both fists up. All three teeth are now lit. | LetterSA #3 on touch-down |
| 9 | Halfpipe | Peeks into the bowl, drops in, rides the curve tilted to its surface while a glowing trail traces the bowl, launches off the tip into a backflip, sticks the landing: "ta-da!" | UI go (placeholder) |
| 10 | سمكة | A fish leaps from the pond. He is startled, gets the idea (bulb, hop), and points at the word card «سمكة» (green س). | JustLikeSamaka on the word reveal |
| 11 | Your turn | «دَوْرُكَ الآن!» pill and mic badge. He leans in with an encouraging nod and wink, then cups his ear. During the 2.0 s window the mic ring fills and the teeth light up one by one like a meter. | ItsYourTurn, then 2.0 s |
| 12 | Success | «ممتاز!», confetti, the letter jiggles, the fish does an encore leap, Thaloub celebrates (two jumps) and waves goodbye. | SeeYouNextTime, then 0.6 s, then complete |

## Audio synchronisation

- Clips are the existing approved assets: GamePlay2 ThisIsLetterSA, LetterSaSaysSA, LetterSA and JustLikeSamaka; GamePlay1 ItsYourTurn and SeeYouNextTime.
- No new voice lines were added and none were replaced. Nothing is missing.
- The clip order is unchanged from M3-A.2/A.3, and only one clip plays at a time (`maxInFlight == 1`).
- Each beat waits for its clip to end, so the animation cannot drift ahead of the voice.
- Measured speech inside each clip (ffmpeg silencedetect):
  - ThisIs: 0.17–2.47 s
  - Says: phrases at 0.16–1.0 and 1.08–1.52; final «سَ» at 1.82–2.30, with the pulse at 2.02.
  - LetterSA: 0.12–0.62 s
  - Samaka: 0.21–1.69 s
- LetterSA is requested from the actor's `land<i>` cue. That is the frame his feet hit the tooth, so the sound comes from the tooth. Each repetition waits for both the clip and the 1 s pulse to finish.
- `speaking = voiceBusy` drives Thaloub's jaw and head beats while a clip plays.

## Files

- `lib/engines/seen_clip/seen_clip_game.dart`: rewritten as a beat director (`SeenPhase`).
- `lib/engines/seen_clip/seen_letter.dart`: new. The vector س: tooth springs, platforms, ride surface, glow, trail, fatha.
- `lib/engines/seen_clip/seen_stage_paint.dart`: new. Pond scene, fish, particles, pills, word card, mic.
- `lib/character/thaloub_actor/fox_acts.dart`:
  - new section: `foxHopTo` (jump between grounds of different heights), `FoxRide`;
  - new performances: `seenArrive`, `seenHop`, `seenRide`, `seenFish`.
- `lib/character/thaloub_actor/thaloub_actor_component.dart`: opt-in `shadow` flag (default on; the ر intro and Run are unchanged).
- Tests:
  - `test/unit/seen_clip_audio_test.dart` and `test/unit/seen_clip_timeline_test.dart`: rewritten.
  - `test/unit/seen_intro_story_frames_test.dart`: new.
  - `test/unit/m3a_seen_frames_test.dart`: retired, because it drew the old rig through the removed timeline API. A copy is in `retired/`.

The old timeline modules `seen_paint.dart`, `seen_math.dart`, `seen_anim_driver.dart` and `seen_thaloob_map.dart` are no longer used by the app. They were left in place and not deleted.

## Evidence

- `seen_intro_simulator.mp4`: the iPhone 17 Pro simulator, landscape, real audio. It runs from launch to the automatic return to the adventure path.
- `sim_*.png`: full-resolution frames from that recording.
- `story/*.png`: the 21 storyboard beats rendered by `seen_intro_story_frames_test.dart` with the live game layers.
