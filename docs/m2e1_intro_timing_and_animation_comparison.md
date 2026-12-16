# M2-E.1 — Intro timing, letter pulse, and slide wipe

Scenes 1–3 stay on the audio-gated state machine. This pass only corrects when the first voice starts, which letter animation plays, and how the pictures change.

Scene 4 is M2-E.2 (`docs/m2e2_scene4_completion_comparison.md`). The runner and the Adventure Path bed are untouched.

## 1. Scene 1 voice

`start()` no longer calls `playIntroVoice`.

Thaloub walks in (`IntroPhase.scene1Walk`, ease-out, 2.6 s, pose `run`). The letter stays hidden. `ThisIsLetterRA.m4a` is requested on the single frame that leaves the walk: pose becomes `wave`, he is on his rest x (`0.70 * worldWidth`), and the opening wipe has already ended (it lasts 0.72 s). A second `start()` does nothing, so a rebuild does not play the line again.

The slide to scene 2 still waits until that clip’s future completes and the wave has been held for at least 1.35 s. A thrown clip still completes the future, so the hold can finish and the wipe can start.

## 2. Letter pulse — HTML source

From `docs/reference/thaloob_run.html` (same file as `assets/games/thaloob_run.html`):

```js
function bump(t, t0) {
  var u = t - t0;
  return u < 0 ? 0 : Math.exp(-6 * u) * Math.cos(u * 16);
}
// hero letter, renderClip
pulse = 0; PULSES.forEach(function (p) { pulse += bump(t, p); });
sc2 *= 1 + 0.12 * pulse;
// rings, one second, ease-out
// r = 90 + 260 * E.out(u); opacity = 0.55 * (1 - u)
// example-word letter only
scale = wr * (1 + 0.18 * bump(t, 9.5));
// word ring: r = 60 + 170 * E.out(u); opacity = 0.50 * (1 - u)
```

`PULSES` is `[1.3, 5.4, 6.2, 7.0, 14.4]`. Each “the letter says” moment is one damped bounce, not a looping sine. The ring is a sibling of the letter, so it does not scale with the bounce.

Port, one function, `htmlLetterPulseScale` in `lib/engines/clip/clip_easing.dart`:

`1 + gain * bump(t, t0)`

| Scene | Gain | Ring | What moves |
|---|---|---|---|
| 1 path letter ر | 0.12 | hero 90→350 | The path letter (fatha included). Disc is not used here. |
| 2 Cairo **رَ** | 0.12 | hero 90→350 | The glyph only. The gold disc stays, with the HTML blob breathe `1 + 0.02·sin(t·2)`. |
| 3 **رَ** inside **رَسَمَ** | 0.18 | word 60→230 | رَ only. `سَمَ`, the board, and the underline do not scale. |

The clock is `pulseT`, reset to 0 inside `_requestVoice` when each clip is requested. It is not a fixed delay and it is not the old 15.9 s timeline. SaysRA and each of the three LetterRA plays each get their own bounce. JustLikeRacama gets the word bounce. After the clip, `bump` has already decayed, so the word sits still on **رَسَمَ**.

ر does not join the next letter, so painting `رَ` and `سَمَ` as two Cairo runs matches `رَسَمَ` and keeps the harakat on the letter that scales.

## 3. Slide — HTML source

The HTML does not pan one scene off and the next one on. The comment on `CUTS` is “hard cuts, hidden under colour stingers.” The horizontal motion is `stg`:

```js
function stg(q) {
  for (var i = 0; i < 3; i++) {
    var p = clamp((q - i * 0.07) / 0.86, 0, 1);
    var X = 1700 * (1 - 2 * E.io(p));
    // translate(X) skewX(-10), or offstage when q <= 0 or q >= 1.2
  }
}
// at a cut c: q = (t - (c - 0.3)) / 0.6
```

- Bands: `#7B3FE4`, `#FFB52E`, `#13A777`.
- Travel: `X` from `+span` to `-span` (right to left).
- Easing: cubic in-out (`E.io`). Stagger `0.07` of q. Each band’s own move is `0.86` of q.
- Skew: −10°.
- Visible while `0 < q < 1.2`. At 1/0.6 q-units per second that is **0.72 s**.
- The picture changes at the cut, which is `q = 0.5`, while the bands cover the stage.

`HtmlStinger` is that function. On a stage wider than 1280 the span is `max(1700, stageWidth + 420)` so the bands still cover the full-bleed world. Easing, stagger, skew, colours, and the 0.72 s window are the HTML values.

The sideways `stageShift` pan is gone. `stageShift` stays 0. Thaloub, the letter, and the board are in the camera layer and swap together at `q = 0.5`. The cream background and the floating shapes do not pan. The shapes keep the HTML spring-in and the small parallax float (`shapes()` / `spring(t, 0.15 + i*0.07, 12, 6)`). The stinger is a layer above them, same as `#stg` at z-index 40.

The same wipe opens scene 1 while he is still walking, and it runs again for scene 1→2 and scene 2→3. No voice is requested during a wipe. The next clip starts in `_finishSlide`, after `q` reaches 1.2.

## 4. Order

1. Opening wipe, Thaloub walking, no voice.
2. Walk ends, wipe already finished, wave begins, `ThisIsLetterRA.m4a` starts once.
3. Clip ends and the 1.35 s wave hold has elapsed.
4. Wipe to scene 2. Under the bands he is on the sound picture.
5. `SaysRA.m4a` once, then `LetterRA.m4a` three times, each after the previous future. Each start retriggers `bump`.
6. Wipe to scene 3.
7. Board finishes its 0.55 s ease-in. Then `JustLikeRacama.m4a`. Only رَ bounces.
8. Hold on **رَسَمَ**. `onComplete` is not called.

## 5. Frames

`docs/m2e1_frames/`, native stage 1560×720 unless noted.

| File | What it shows |
|---|---|
| `01_entrance_stinger.png` | Walk in progress, green band leaving to the left, no letter |
| `02_walk_no_voice.png` | Still walking, wipe finished, letter still hidden |
| `03_wave_this_is_letter.png` | Stopped, waving, path ر at the bounce peak (`bump` = 1) |
| `04a_slide_1_to_2_enter.png` | Violet then gold bands entering from the right over scene 1 |
| `04_slide_1_to_2.png` | Mid-wipe, stage covered. Matches `ref_html_stinger.png` |
| `04b_slide_1_to_2_leave.png` | Bands gone, scene 2 underneath (swap happened at q = 0.5) |
| `05_says_ra_pulse.png` | رَ at the SaysRA bounce peak. Disc not scaled |
| `06_letter_ra_1.png` | First LetterRA, bounce peak |
| `07_letter_ra_2.png` | Second play, ring expanding (HTML `90+260·out`) |
| `08_letter_ra_3.png` | Third play, bounce decaying |
| `09_slide_2_to_3.png` | Same wipe into the example |
| `10_rasama_lead_pulse.png` | رَ at the word bounce peak (`1 + 0.18`) |
| `10b_rasama_lead_ring.png` | Word ring centered on رَ, not on the board |
| `11_rasama_after_audio.png` | Same word, bounce finished, still on screen |
| `ref_html_letter_pulse.png` | 1280 reference: `letter(t=5.5, shot 2)` — path ر, ring, sparks |
| `ref_html_word_pulse.png` | 1280 reference: HTML word card at t=9.55 (رُ only, plus the ring). Not the shipping picture |
| `ref_html_stinger.png` | 1280 reference: `stg(0.55)` |

The shipping scene 2 is still the gold disc and Cairo **رَ**. The shipping scene 3 is still the pointing board and **رَسَمَ**. The reference frames show the HTML drawing those formulas were measured on. The bounce and the ring use the same math.

## 6. Tests

- `test/unit/intro_scene_sequence_test.dart` — no voice during the walk or the opening wipe; one `ThisIsLetterRA` when the wave starts; `start()` again does not add another; no SaysRA until the wipe finishes; picture swaps at q ≥ 0.5 while `stageShift` stays 0; LetterRA exactly three times; no overlap; scene 3 holds without `onComplete`; a thrown clip still reaches the wipe.
- Same file — `pulseScaleForScene(1)` and `(2)` are `1 + 0.12·bump`; scene 3 is `1 + 0.18·bump`; `HtmlStinger.bandX` matches `+span`, `0`, and `-span` at the HTML sample points; the example word is `رَ` + `سَمَ`.
- Clip parity, runner level, and Adventure Path audio tests still pass.
- `dart analyze` on the clip and audio files: two existing `prefer_const` infos, no errors.

## 7. Remaining differences

- Fox rest positions stay the approved fractions (0.70 / 0.72 / 0.74 of the world), not the HTML 900 / 900 / 270 on a 1280 stage. The walk is still the 2.6 s ease-out, not the HTML run from t=1.9 to t=3.4 with `tScale`.
- Shot 2’s camera push (`z ≈ 1.3`, `cx ≈ 700`) is not applied. It would crop the full-bleed picture.
- Stinger travel uses a wider span on phones wider than 1280. The curve is the same.
- Scene 2 and 3 keep the approved art. They do not put back the path letter at (520, 365) or the pomegranate / «رُمّانة» card.
- No synth whoosh. Educational audio is the four m4a files only.
- Scene 4 is built in M2-E.2. This note only covers scenes 1–3.
- iPhone 17 Pro simulator (`--dart-define=RA_CLIP=1`), landscape, full-bleed. Shots in `docs/m2e1_frames/sim/`:
  - `t0.png`, `t1.png` — walking, letter hidden.
  - `t2.png` — stopped, waving, path ر on screen.
  - `t3.png`, `live_a.png`, `live_c.png` — scene 2, purple ring around رَ, gold disc not scaling with it.
  - `t4.png`, `live_b.png` — scene 2 between rings.
  - `t5.png`–`t7.png` — scene 3 held on the board and **رَسَمَ** after the line. It does not advance.
  The 0.72 s colour bands are easy to miss between screenshots. `04a`, `04`, `04b`, and `ref_html_stinger` are the wipe itself.
