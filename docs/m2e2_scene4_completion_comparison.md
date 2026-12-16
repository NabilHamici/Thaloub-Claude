# M2-E.2 — Scene 4 your-turn, success, and exit

Scenes 1–3 are unchanged. Scene 4 continues the same state machine, the same `AudioManager.playIntroVoice`, and the same `stg` colour-band wipe.

## 1. Audio

Measured with `afinfo`. Files are the existing GamePlay1 assets. Nothing was synthesized or substituted.

| Clip | Path | Duration |
|---|---|---|
| This is the letter | `assets/GamePlay1/ThisIsLetterRA.m4a` | 1.748 s |
| Says رَ | `assets/GamePlay1/SaysRA.m4a` | 2.601 s |
| Letter رَ | `assets/GamePlay1/LetterRA.m4a` | 1.001 s |
| Just like رَسَمَ | `assets/GamePlay1/JustLikeRacama.m4a` | 2.068 s |
| Your turn | `assets/GamePlay1/ItsYourTurn.m4a` | 1.343 s |
| See you next time | `assets/GamePlay1/SeeYouNextTime.m4a` | 3.135 s |

Scene 2 still plays `LetterRA.m4a` three times. Scene 4 plays that same file once more, with the bounce. `ItsYourTurn.m4a` and `SeeYouNextTime.m4a` play once each.

A clip finishes on `onPlayerComplete`. If the player errors, or never completes, the existing wait ends at duration + 500 ms. The thrown-hook test walks the whole intro to `onComplete`, including the 1.0 s pulse gate after a failed `LetterRA`. Leaving the screen calls `cancelIntroVoice`, which stops only the voice player and drops that wait. The adventure bed is not stopped.

## 2. Sequence

1. Scene 3 line ends. The board stays for **1.0 s** (`scene3HoldDur`).
2. `slideTo4` runs `HtmlStinger` (0.72 s, cubic in-out, violet / gold / green, right to left). No voice. The picture swaps at `q = 0.5`.
3. Scene 4 is the your-turn card: Thaloub pointing, path letter ر on the lavender blob, caption «دَوْرُكَ الآن!», mic icon. Not the cheer.
4. `ItsYourTurn.m4a` starts only after the wipe has finished (`q` past 1.2).
5. When that future completes, `LetterRA.m4a` and `htmlLetterPulseScale` start on the same frame (`pulseT` is set to 0 inside `_requestVoice`).
6. Success waits until **both** that future has completed and `pulseT >= 1` (the HTML ring window). A finished clip does not skip a pulse that is still moving. A finished pulse does not skip a clip that is still playing.
7. Success and `SeeYouNextTime.m4a` start together. The cheer hop, letter wiggle, caption bump, check bump, and confetti run once.
8. The cheer pose, green caption, and check stay up for the rest of the clip. The hop stops at 1.2 s and does not restart. `SeeYouNextTime` is 3.135 s, so the hold is longer than the HTML’s two-second window.
9. `slideOut` is the same wipe. No voice. The success picture stays until the bands cover it.
10. `onComplete` runs only after `q` reaches 1.2. That is the existing path callback: `RaClipScreen` pops `true`, and the adventure path marks step 1 done. Home still pops `false`.

`start()` returns immediately once the intro has begun, so a rebuild does not replay a clip or restart a wipe.

## 3. HTML success — source

From `docs/reference/thaloob_run.html` (same file as `assets/games/thaloob_run.html`). Shot 4 begins at `CUTS[2] = 11.6`. The success beat is `t >= 14.4`. The exit wipe is `startFinal` at `t = 15.6`.

```js
// rigCue, shot 4
S.X = 330; setView('front', 1);
if (t < 12.4) pose = 'hmm';
else if (t < 14.4) pose = 'point';
else { pose = 'cheer'; jy = t < 15.6 ? Math.abs(Math.sin((t - 14.4) * 7)) * 60 : 0; }

cheer(t, J) {
  J.aL = arm(1, 150, 166 + 10 * Math.sin(t * 10));
  J.aR = arm(-1, 150, 166 + 10 * Math.sin(t * 10 + 1.5));
  J.mouth = 1; J.blink = 0.7; J.tr = 20 * Math.sin(t * 9);
}

// letter
if (sh === 4) { lx = 880; ly = 360; sc2 = 0.88 * spring(t, 11.6, 12, 6); }
sc2 *= 1 + 0.12 * pulse;                 // PULSES includes 14.4
if (t > 14.4) rot = Math.sin((t - 14.4) * 14) * 8 * Math.exp(-(t - 14.4) * 3);

// blob
if (sh === 4) { bx = 880; by = 350; br = 285; bc = '#E6DAFF'; }

// caption, t in (11.9, 15.5)
text = t < 14.4 ? 'دَوْرُكَ الآن!' : 'ممتاز!';
fill = t < 14.4 ? '#7B3FE4' : '#13A777';
scale = t < 14.4 ? spring(t, 11.9, 14, 7) : 1 + 0.1 * bump(t, 14.4);

// mic at (880, 636). Icon before 14.4, check after.
// scale *= t < 14.4 ? 1 + 0.04*sin(t*9) : 1 + 0.12*bump(t, 14.4)

// one confetti burst at t = 14.4, not a loop
burst(880, 330, [gold, purple, green, orange, pink], 36, 420, 'conf');
burst(330, 380, [gold, pink, blue], 24, 380, 'conf');
```

The ring at that beat is the same hero ring as scenes 1 and 2: visible while `0 < u < 1`, radius `90 + 260 * E.out(u)`, opacity `0.55 * (1 - u)`.

`finalStep` uses the same `stg` bands. Its clock is `(now - t0) / 750` (about 0.90 s). The live intro does **not** use that second clock. Entry, 1→2, 2→3, 3→4, and the exit all use the shared 0.72 s `HtmlStinger`.

## 4. What was ported

| HTML | Native |
|---|---|
| `1 + 0.12 * bump` | `htmlLetterPulseScale`, gain 0.12, same function as scenes 1 and 2. Scene 4 calls `pulseScaleForScene(4)`. |
| Hero ring | `htmlSoundRing` in world units, not inside the 0.88 scale. |
| `sin(u*14)*8*exp(-3u)` | `htmlSuccessLetterRotation`. Decays. Not looped. |
| `abs(sin(u*7))*60` until 1.2 s | `htmlSuccessJump`. Then `jy = 0` while the cheer pose, green caption, and check remain. |
| Caption `1 + 0.1 * bump` | `htmlSuccessCaptionScale`. Purple «دَوْرُكَ الآن!» before success, green «ممتاز!» after. |
| Mic check and `1 + 0.12 * bump` | Same glyph and bump, once, at success. |
| Confetti at the letter and at Thaloub | `ClipParticles` burst once. It is not replayed during the hold. |
| Cheer pose | Existing rig pose `cheer` (both arms up). |
| Fox x = 330, letter x = 880 on a 1280 stage | `330/1280` and `880/1280` of the full-bleed world width. |
| `stg` | Existing `HtmlStinger`. `stageShift` stays 0. |

The your-turn picture uses the settled point pose, not the 0.8 s `hmm` that opens the HTML shot. The line and the letter sound share that one picture so the pose does not change under the voice.

## 5. Differences

- Thaloub stays at the intro scale `u = 1.85`. HTML shot 4 uses `U = 2`. A scale pop on the wipe would break the continuous intro.
- The stage is full-bleed, so x positions are fractions of the world width, not 330 and 880 pixels. Vertical sizes (blob radius 285, caption, mic) stay in the 720-tall world.
- The HTML mic ring fills over two seconds as a scripted “listening” meter. This build does not record and does not run speech recognition, so that arc stays empty. The icon is shown during your-turn and the letter. The green check replaces it only when success starts.
- HTML hides the caption and the mic at `t = 15.5`, about 1.1 s into success, then wipes at 15.6. Here they stay up until `SeeYouNextTime.m4a` finishes (3.135 s). The hop, wiggle, bumps, and confetti still play once and settle.
- The exit wipe is the shared 0.72 s `stg`, not `finalStep`’s 0.90 s clock.
- No synth chime. Success audio is `SeeYouNextTime.m4a` only.
- Shot 2 still plays `LetterRA.m4a` three times. Scene 4 adds one play. That is the scene 4 “exactly once”, not a change to scene 2.

## 6. Frames

Painted stage grabs in `docs/m2e2_frames/` (native world 1560×720, HTML reference 1280×720):

| File | What it shows |
|---|---|
| `01_scene4_idle.png`, `02_your_turn.png` | Pointing Thaloub, purple «دَوْرُكَ الآن!», still letter, mic icon. No cheer. |
| `03_ra_pulse.png` | Same card at the bump peak (`pulseT = 0`). |
| `04_ra_ring.png` | Hero ring around the path letter (`pulseT = 0.22`). |
| `05_success_entrance.png` | Cheer, hop (`jy` matches `htmlSuccessJump(0.18)`), green «ممتاز!», check, one confetti burst. |
| `06_success_hold.png` | Same success picture at 2.8 s. Hop finished (`jy = 0`). Caption and check still up. Confetti gone. |
| `07_exit_wipe.png` | Violet, gold, and green bands entering from the right over the cheer. |
| `ref_html_your_turn.png` | `letter` / `blob` / `uiChrome` at t = 12.8, pose `point`. |
| `ref_html_success.png` | Same HTML painters at t = 14.58, pose `cheer`. |

The native card and the HTML reference use the same caption colours, the same check, the same lavender blob, and the same path letter. The HTML your-turn frame also shows the filling listen arc, which the native frames leave empty.

## 7. Tests

- `test/unit/intro_scene4_sequence_test.dart`
  - No scene 4 voice while scene 3 is still speaking, during the 0.2 s hold, or during `slideTo4`.
  - `ItsYourTurn` once, only after the wipe. `start()` again does not add another.
  - `LetterRA` and `pulseT = 0` on the same frame. `pulseScaleForScene(4)` equals scene 2.
  - Success does not start while the pulse is still under 1.0 s, even if the clip has finished.
  - Success and `SeeYouNextTime` start together. After 2.5 s the phase is still success, the pose is still `cheer`, `jy` is 0, and `onComplete` has not run.
  - Exit wipe does not start before that clip ends, plays no voice, and calls `onComplete` only after the wipe.
  - `cancelForExit` does not replay or advance.
  - A thrown clip still reaches the exit, and scene 4 still waits out the pulse.
- `test/unit/intro_scene_sequence_test.dart` — scenes 1–3 order, three scene-2 `LetterRA` plays, no overlap, scene 3 still holding at 0.2 s, scene-1 error recovery.
- `test/unit/m2e2_scene4_frames_test.dart` — frames above. Entrance `jy` matches the HTML hop. Hold `jy` is 0.
- Clip parity, runner level, and Adventure Path audio tests passed.
- `flutter analyze`: no errors. Remaining items are the existing infos (and one existing unused-variable warning). The two `prefer_const` infos in `clip_scene_paint.dart` were already there.

## 8. Simulator

iPhone 17 Pro (`B67260E0-4600-4F0B-9BE6-B0CCC0CB6034`), `flutter run --dart-define=RA_CLIP=1`. Shots are in `docs/m2e2_frames/sim/`.

| File | What was on screen |
|---|---|
| `t0.png` | Scene 1 walk. Letter hidden. Full-bleed. Home button. Scenes 1–3 were not redesigned. |
| `t8.png` | Scene 2 gold disc and Cairo رَ, Thaloub talking. Unchanged. |
| `turn.png`, `pulse.png` | Scene 3 board رَسَمَ, Thaloub pointing, during the hold before the wipe. |
| `success.png` | Live colour-band wipe into Scene 4. Violet, gold, and green bands, skewed, covering the board from the right. Same `stg` as scenes 1–3. |
| `hold.png` | Scene 4 your-turn. Pointing Thaloub, path letter on the lavender blob, purple «دَوْرُكَ الآن!», mic icon. Not the cheer. |
| `t16.png` | Success entrance. Cheer, green «ممتاز!», green check, confetti, purple ring, path letter. Full-bleed. |
| `t18.png`, `exit.png` | Success hold about two seconds later. Cheer, caption, and check still up. Confetti and ring gone. The entrance did not restart. |
| `t20.png`, `t22.png`, `t23.png`, `now1.png` | Black. `onComplete` popped the only route. `RA_CLIP=1` makes `RaClipScreen` the root, so the pop has nothing underneath. From the adventure path the same pop returns to the path and marks step 1 done. |

The letter-pulse ring (between your-turn and success) and the 0.72 s exit wipe were not caught live. The sample gaps were wider than those beats, and the root route is already black once the wipe finishes. Painted `04_ra_ring.png` and `07_exit_wipe.png` show those two beats. The live entry wipe is the same band painter the exit uses.

The black pill on the far left of landscape shots is the iPhone 17 Pro Dynamic Island, not a game object.
