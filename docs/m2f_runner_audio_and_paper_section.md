# M2-F — Runner collection audio, background music, footsteps & paper section

Intro Scenes 1–4 were not modified. Changes are limited to Thaloob Run gameplay and `AudioManager` runner channels.

## 1. Audio assets

Measured with `afinfo`. Nothing was synthesized or substituted.

| Role | Path | Duration | Notes |
|---|---|---|---|
| Letter collect | `assets/GamePlay1/LetterRA.m4a` | 1.001 s | Same file as intro letter VO |
| Background music | `assets/GamePlay1/BackGroundMusic.m4a` | 69.844 s | Mono AAC; looped with `ReleaseMode.loop` |
| Footsteps | `assets/GamePlay1/FootSteps.mp3` | 1.992 s | **Actual pack file is `.mp3`**, not `FootSteps.m4a` |

Loop suitability: the bed is long enough for a run and is started once with `ReleaseMode.loop`. A short seam at the 69.8 s wrap is possible; the file was not edited to crossfade.

## 2. Player / channel architecture

Extended the existing `AudioManager` (audioplayers). No parallel audio system.

| Channel | Player field | Used for |
|---|---|---|
| UI | `_ui` | Jump / coin pop / obstacle (unchanged) |
| Voice | `_vo` | Intro VO only |
| Adventure bed | `_bed` | Adventure Path open once |
| Runner music | `_runMusic` | Looping `BackGroundMusic.m4a` |
| Runner feet | `_runFoot` | Cadence-triggered `FootSteps.mp3` |
| Runner FX | `_runFx` | One-shot `LetterRA.m4a` on orb collect |

Constants: `RunnerAudio` in `lib/core/audio/audio_manager.dart`.

Mute (`setEnabled(false)` / HUD mute) stops all channels including runner. Unmuting during an active run restarts the bed once.

## 3. Music lifecycle

1. CTA starts the countdown (`start()`).
2. When the countdown finishes and `state` becomes `'run'`, `startRunnerMusic()` runs **once** (`_runnerMusicStarted` + `_runnerMusicActive` guards).
3. Updates / rebuilds do not restart it.
4. App pause / inactive / hidden → `pauseRunnerMusic()`; footsteps stop.
5. App resume → `resumeRunnerMusic()` if the bed was active and state is `run` or `finish`.
6. Home, complete, `onRemove`, and screen `dispose` call `stopRunnerAudio()`.

## 4. Footstep sync

Run pose uses `p = t * 10` (same as `thaloob_rig.dart`). Each `sin(p)` zero-crossing is one foot plant.

Footsteps play only when:

- `state == 'run'`
- grounded
- `freeze <= 0` (letter-catch slowdown)
- `stumbleT <= 0`
- pose is `run`
- app not audio-paused

They stop for jump (`leap`), collection freeze, victory (`end`), pause, and exit. A busy gate (~220 ms) prevents stacked plays; each plant restarts the foot player instead of overlapping.

## 5. Letter collection trigger

On confirmed glowing-letter (`orb`) collect — after `o.done = true`, with burst / slot-fly / freeze unchanged:

- `playRunnerLetterRa()` → `LetterRA.m4a` exactly once per orb
- Footsteps stop for the freeze window
- Gold `coin` collects still use `UiSfx.uiPop` only — never LetterRA
- The same orb cannot fire again (`done` stays true)

## 6. Paper section catch count

**Before (HTML + earlier native):** five gold-coin arcs in the notebook band (`mkArc` at 6775, 7900, 8675, 9700, 10375) → **25** coins. The live feel was a long paper stretch with repeated coin-catch beats (often described as four catch groups before the letter).

**After (M2-F):**

```dart
RaRunConfig.paperArcCount = 2;       // scoped; does not change letter quota
RaRunConfig.coinsPerPaperArc = 5;
```

Kept arcs at **6775** and **8675**. Removed **7900**, **9700**, and **10375**. Bushes and the paper orb at 10500 remain. `paperW0` / `paperW1` unchanged. Letter `quota` stays **3**. Coin pickup behavior unchanged.

Total paper coins: **10**.

## 7. Files changed

- `lib/core/audio/audio_manager.dart` — `RunnerAudio`, runner players, lifecycle APIs
- `lib/engines/thaloob_run/thaloob_run_game.dart` — letter FX, music start, foot sync, pause, dispose
- `lib/features/ra_run/ra_runner_screen.dart` — stop audio on home / complete / dispose
- `lib/features/ra_run/ra_run_config.dart` — `paperArcCount` / `coinsPerPaperArc`; level arcs
- `test/unit/runner_audio_test.dart` — new
- `test/unit/ra_run_level_test.dart` — coin / arc expectations
- `test/unit/letter_catch_test.dart` — runner audio hook so LetterRA does not hit real I/O

## 8. Tests

Passed:

- `test/unit/runner_audio_test.dart` (letter once, coin silent, music once, pause/resume/stop, foot cadence + stop conditions, busy gate, two paper arcs)
- `test/unit/ra_run_level_test.dart`
- `test/unit/letter_catch_test.dart`
- `test/unit/intro_scene_sequence_test.dart` / `intro_scene4_sequence_test.dart`
- `test/unit/adventure_audio_session_test.dart` / `test/widget/adventure_audio_session_test.dart`
- `test/widget/game_viewport_test.dart`

`flutter analyze` on touched libs: no errors (existing infos only).

## 9. Simulator

iPhone 17 Pro (`B67260E0-4600-4F0B-9BE6-B0CCC0CB6034`), `flutter run --dart-define=RA_RUN=1`.

Shots in `docs/m2f_frames/sim/`:

| File | Result |
|---|---|
| `01_run_start.png` | Start CTA «هَيّا نَبْدَأ» on the runner wash. App launched successfully. |
| `02_jump.png` … `05_later.png` | Same start overlay — Simulator UI tap automation was unavailable in this environment (`osascript` could not target the Simulator process), so the CTA was not pressed and mid-run / paper frames were not captured live. |

Audio cannot be proven from still frames. Verification for music, footsteps, and LetterRA relies on the unit hooks in `runner_audio_test.dart` (channel path + once-per-session + cadence + stop conditions). Paper arc reduction is proven by `ra_run_level_test.dart` / `runner_audio_test.dart` (10 coins, arcs only at 6775 and 8675).

An on-device ear check after tapping «هَيّا نَبْدَأ» is still recommended: music after countdown, steps while running, silence in air / catch freeze, LetterRA on orb, and only two coin arcs before the paper letter.

## 10. Limitations

- `FootSteps.mp3` is ~2 s; plants restart it so the attack of the clip is heard at gait rate. It is not a single-sample tick.
- BGM loop has no authored crossfade.
- Music starts when gameplay run begins, not on the pre-run CTA.
- Paper section world length is unchanged; only two arcs spawn inside it, so part of the notebook band is emptier than the HTML reference.
