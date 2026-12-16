# M3-A — Path 3 Letter س intro — HTML visual & animation parity (no audio)

## 1. HTML source and assets

**Repository status before this task:** no Letter س HTML file existed under `docs/reference/` or `assets/games/`.

**Source of truth used:** the complete Claude HTML preview pasted in the M3-A brief (`Thaloob – حَرْفُ السِّين`, stage 1280×720, continuous `t` 0…15.5).

Saved notes: `docs/reference/thaloob_seen_intro.SOURCE.txt`.

**Assets referenced by the HTML:**

| Kind | Detail |
|---|---|
| Font | Cairo 700/900 (Google Fonts in HTML; app uses bundled `assets/fonts/Cairo.ttf`) |
| Images | **None** — all art is procedural SVG / Canvas |
| Audio | Oscillator tones + `speechSynthesis` — **not ported** (M3-A exclusion) |
| Character | Inline compact `foxSVG` in HTML preview only — **production app uses Fox_parts / `ThaloobFlameComponent` (see M3-A.1)** |

## 2. Original animation timeline (HTML)

`END = 15.5`, pulses `PUL = [1.3, 5.4, 6.2, 7.0]`.

| t (s) | Beat |
|---|---|
| 0.3–1.3 | Letter س stroke draws; blob grows |
| 1.3+ | Letter bounce + rings; fatha springs in |
| 1.5–2 | Title «حَرْفُ السِّين» drops in |
| 1.6–3.1 | Compact fox runs in from the left |
| 3.1–3.7 | Skid / stop near the letter |
| 3.7–5 | Wave / talk at x≈950 |
| 5–7.4 | Listen pose; token chips fly on pulses |
| 7.4–8.3 | Letter moves; fox runs left (dir −1) |
| 8.5–9.4 | Fish leap + water + splash |
| 9.5–10.2 | Fox reacts; word «سمكة» springs |
| 10.8–11.6 | Letter / blob shift toward center |
| 11–12.75 | Flip + leap onto letter tooth |
| 12.9+ | «دَوْرُكَ الآن!» + mic ring (visual) |
| 14.4+ | «ممتاز!» + check + confetti + cheer |
| 15.5 | Timeline ends |

Easing: cubic in/out, spring `sp`, bump `bp` (same formulas as the HTML `E` / `sp` / `bp`).

## 3. Character (updated in M3-A.1)

**HTML preview** still uses a compact geometric `foxSVG` for motion reference only.

**Native production** (M3-A.1): shared SVG Thaloub rig — `ThaloobFlameComponent` + Fox_parts — same character identity as Letter ر and the runner.

Motion numbers from the HTML `fox(t, L)` function live in `SeenAnimDriver`; pose/world mapping is `SeenThaloobMap`. Compact fox renderer `seen_fox.dart` was removed.

Full write-up: `docs/m3a1_production_thaloub_rig_parity.md`.

## 4. Native architecture

| Piece | Path |
|---|---|
| Math / letter pose | `lib/engines/seen_clip/seen_math.dart` |
| HTML motion driver | `lib/engines/seen_clip/seen_anim_driver.dart` |
| Pose → production rig | `lib/engines/seen_clip/seen_thaloob_map.dart` |
| Scene paint | `lib/engines/seen_clip/seen_paint.dart` |
| Flame game | `lib/engines/seen_clip/seen_clip_game.dart` |
| Screen | `lib/features/sa_clip/sa_clip_screen.dart` |

- Full-bleed runner camera (`applyRunnerCamera`); design 1280 composition centered via `originX`.
- Continuous timeline (no artificial scene machine).
- Path 3 (`i == 2`) opens `SaClipScreen` through the existing iris navigator.
- Completion pops `true` after `t == 15.5` + 0.6 s settle; home pops `false`.
- Debug: `--dart-define=SA_CLIP=1`.
- Audio added in **M3-A.2** (`docs/m3a2_seen_intro_audio_and_letter_parity.md`).

Letter ر intro and Thaloob Run were not modified.

## 5. HTML vs native

Painted frames: `docs/m3a_frames/`.

| Frame | HTML beat |
|---|---|
| `01_t0_5_letter_draw.png` | Stroke drawing |
| `02_t2_2_fox_run_in.png` | Fox run-in |
| `03_t4_0_wave.png` | Wave |
| `04_t6_0_listen_pulses.png` | Listen + tokens |
| `05_t8_8_fish.png` | Fish + water |
| `06_t9_8_word.png` | Word سمكة |
| `07_t12_4_leap.png` | Leap to tooth |
| `08_t14_6_success.png` | Success / confetti |

## 6. Differences / gaps

- HTML start CTA overlay is omitted — Path 3 opens like Path 1 (card tap starts the clip). Timeline itself matches from `t = 0`.
- HTML scrubber / replay chrome is preview-only; not in the child app.
- Character art is production Thaloub (M3-A.1); HTML compact fox limb angles are mapped to discrete poses (see `m3a1_production_thaloub_rig_parity.md`).
- Letter stroke uses `PathMetric` dash reveal; layer offsets match HTML shadow stack.
- Mic ring fills visually; **no** recording / ASR / audio (by design).
- No HTML synth / `speechSynthesis` (by design).
- Confetti / dust particle seeds are deterministic formulas from the HTML, not random.

Do **not** claim 100% pixel parity.

## 7. Tests and simulator

Passed:

- `test/unit/seen_clip_timeline_test.dart` — timeline, fox states, no audio, home vs complete
- `test/unit/m3a_seen_frames_test.dart` — frames above
- `test/widget/sa_clip_path_test.dart` — Path 3 opens `SaClipScreen`
- Regression: ر intro sequence, runner level, adventure path widget tests

`flutter analyze` on new libs: no errors.

Simulator (iPhone 17 Pro, `SA_CLIP=1`): shots in `docs/m3a_frames/sim/`.

| File | Result |
|---|---|
| `s01.png`–`s03.png` | Live timeline (letter, fox, water/fish/word). Full-bleed landscape. Home button present. |
| `s04.png` | After `t = 15.5`, completion replaced the root route with the adventure path at progress 3 (Path 3 done; current card is step 4 «لعبة س»). Confirms exit wiring. |
| `s05.png` | Same path settle. |

Painted frames remain the timestamped beat sheet.

## 8. Files changed

- `lib/engines/seen_clip/seen_math.dart` (new)
- `lib/engines/seen_clip/seen_anim_driver.dart` / `seen_thaloob_map.dart` (M3-A.1; replaced compact `seen_fox.dart`)
- `lib/engines/seen_clip/seen_paint.dart` (new)
- `lib/engines/seen_clip/seen_clip_game.dart` (new; hosts production Thaloub)
- `lib/features/sa_clip/sa_clip_screen.dart` (new)
- `lib/features/fatha_path/adventure_path_screen.dart` — Path 3 → `SaClipScreen`
- `lib/app/app.dart` — `SA_CLIP=1`
- `test/unit/seen_clip_timeline_test.dart` (new)
- `test/unit/m3a_seen_frames_test.dart` (new)
- `test/widget/sa_clip_path_test.dart` (new)
- `docs/m3a_letter_seen_intro_parity.md` (this file)
- `docs/m3a_frames/*.png`
- `docs/reference/thaloob_seen_intro.SOURCE.txt`
