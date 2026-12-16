# M3-A.2 — Letter س intro audio + clearer SA letter

## Audio assets (GamePlay2)

| Clip | Path | `afinfo` duration |
|---|---|---|
| This is letter SA | `assets/GamePlay2/ThisIsLetterSA.m4a` | 2.516 s |
| Letter SA says SA | `assets/GamePlay2/LetterSaSaysSA.m4a` | 2.324 s |
| Letter SA | `assets/GamePlay2/LetterSA.m4a` | 1.001 s |
| Just like Samaka | `assets/GamePlay2/JustLikeSamaka.m4a` | 1.727 s |

Declared under `assets/GamePlay2/` in `pubspec.yaml`. Constants: `IntroAudio.thisIsLetterSa` … `justLikeSamaka` (+ durations) in `lib/core/audio/audio_manager.dart`.

Playback uses existing `AudioManager.playIntroVoice` / `cancelIntroVoice` (same channel as Letter ر).

## Exact sequence and trigger points

Timeline still runs `t = 0 … 15.5` with production Thaloub.

1. **Entrance (no VO)** — Thaloub runs in (`t ≈ 1.6–3.7`).
2. **Wave start (`t = 3.7`)** — timeline **holds** (teach hold). Pose stays `wave`.
3. **`ThisIsLetterSA.m4a` once** — starts on wave; **no** letter pulse.
4. When (3) finishes → **`LetterSaSaysSA.m4a` once**.
5. **Final “SA” pulse** — energy peak of the closing “SA” ≈ **2.02 s** into the Says clip (`IntroAudio.letterSaSaysFinalSaAt`). At that instant `pulseT = 0`, driving the **existing** `SeenMath.bump` scale (`1 + 0.1 * bump`) and ring (`u` on `[0,1)`). Pulse is **not** armed at Says start.
6. After Says audio **and** that pulse cycle (`pulseDur = 1.0 s`) finish → gap `0.28 s`.
7. **`LetterSA.m4a` × 3**, each with `armPulse: true` (pulse + audio in parallel). Next rep waits until **both** voice complete and `pulseT ≥ 1.0`. No overlap (`maxInFlight == 1` in tests).
8. Teach ends → timeline resumes at **`t = 7.4`** (skips HTML listen-pulse window `5.4/6.2/7.0`, which VO now owns).
9. Fish / water continue on the original timeline.
10. **Word reveal** — when `t ≥ 9.62` (سمكة spring visible) → **`JustLikeSamaka.m4a` once**. No teach hold; fish motion undisturbed.

Duplicate guards: one-shot `_waveAudioStarted` / `_samakaPlayed`; `_voiceSeq` + `cancelForExit` on home, complete, dispose, pause/detach/hidden, and `onRemove`.

## Pulse sync confirmation

| Event | Pulse arm |
|---|---|
| ThisIsLetterSA | none |
| LetterSaSaysSA | delayed to **2.02 s** (final SA) |
| LetterSA × 3 | at each clip start |
| JustLikeSamaka | none |

Animation parameters unchanged: same `SeenMath.bump` / ring easing as HTML `PUL` pulses. Audio adds an extra origin via `audioPulseT` in `SeenScenePaint.letterPulseAmount` / `_rings`.

## Three SA repetitions

Confirmed in `test/unit/seen_clip_audio_test.dart`: exactly three `IntroAudio.letterSa` plays, non-overlapping, each with its own pulse cycle.

## Fish-scene audio

`JustLikeSamaka` fires at word reveal (`wordRevealT = 9.62`), not at fish dive start (~8.5).

## Corrected letter rendering

**Before:** HTML stroke path (`letterPath`) — thick rounded tube that young readers often misread.

**After:** Cairo **`سَ`** (seen + fatha after spring at `t > 1.35`) with a soft dual purple shadow (not a 6-layer extrusion) + gold fatha highlight. Position, scale, pulse gain (`0.1`), rings, and tooth landing math (`SeenLetterPose.tooth`) preserved. Thaloub / scene layout unchanged.

## Lifecycle

- `SeenClipGame.cancelForExit` + `onRemove` / `lifecycleStateChange`
- `SaClipScreen.dispose` / leave paths call `cancelForExit`

Letter ر intro VO and runner audio channels untouched.

## Tests

| Suite | Result |
|---|---|
| `test/unit/seen_clip_audio_test.dart` | order, final-SA delay, ×3, Samaka, cancel, debugSeek |
| `test/unit/seen_clip_timeline_test.dart` | END + complete with teach hold |
| `test/unit/m3a_seen_frames_test.dart` | frames re-rendered |
| `test/unit/intro_scene_sequence_test.dart` | Letter ر regression |
| `test/unit/runner_audio_test.dart` | runner regression |
| `test/widget/sa_clip_path_test.dart` / `adventure_path_test.dart` | Path nav |
| `flutter analyze` (seen_clip / sa_clip / audio_manager) | infos only |

## Simulator evidence

Painted beats: `docs/m3a_frames/*.png` (clearer Cairo سَ).  
Live sim shots: `docs/m3a_frames/sim/` (re-capture with `SA_CLIP=1` after this change).

## Limitations

- Final-SA offset (2.02 s) is from waveform energy peaks, not forced-alignment ASR; if the VO asset is re-recorded, re-measure `letterSaSaysFinalSaAt`.
- Teach hold freezes the continuous HTML clock at the wave so VO can finish; after teach, `t` jumps to **7.4** (listen HTML pulses are not replayed visually as timeline bumps).
- `LetterSA` (~1.0 s) and `pulseDur` (1.0 s) are nearly equal; wait uses **max** of both via sequential checks.
- Gold fatha stroke is a highlight on top of the Cairo diacritic, not a second orthography.
