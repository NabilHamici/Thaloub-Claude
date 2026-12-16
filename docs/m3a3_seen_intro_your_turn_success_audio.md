# M3-A.3 — Letter س Your Turn & success audio

## Sequence (after M3-A.2)

M3-A.2 teaching + Samaka unchanged.

| Step | Trigger | Audio / action |
|---|---|---|
| 1 | `t ≥ 9.62` word reveal | `JustLikeSamaka.m4a` once (M3-A.2) |
| 2 | Samaka **finished** and `t ≥ 12.9` (Your Turn caption) | `ItsYourTurn.m4a` once |
| 3 | ItsYourTurn **finished** | Wait **exactly 2.0 s** (timeline held at `13.2`) |
| 4 | Wait complete | Jump to success `t = 14.4`, start existing success visuals |
| 5 | Success begins | `SeeYouNextTime.m4a` once, **in parallel** with cheer/confetti |
| 6 | SeeYouNextTime **finished** | Settle 0.6 s → `onComplete` |

Assets (existing GamePlay1, shared with Letter ر):

| Clip | Path | Duration |
|---|---|---|
| ItsYourTurn | `assets/GamePlay1/ItsYourTurn.m4a` | 1.343 s |
| SeeYouNextTime | `assets/GamePlay1/SeeYouNextTime.m4a` | 3.135 s |

## Trigger details

- **Your Turn** UI already springs at `t > 12.9` (`SeenScenePaint`). VO starts only when that time is reached **and** Samaka has completed (`_samakaDone`), so the clips never overlap.
- While Your Turn VO + 2 s wait run, timeline is held at `yourTurnHoldT = 13.2` (Your Turn caption visible; success not yet).
- Success visuals (`ممتاز!`, confetti, cheer pose) use the existing `t ≥ 14.4` path — not redesigned.
- Completion no longer fires at raw `t == 15.5`; it waits for SeeYouNextTime so the success scene is not cut short (~3.1 s VO vs ~1.1 s remaining HTML clock).

## Lifecycle

- Same `AudioManager.playIntroVoice` / `cancelIntroVoice` as M3-A.2.
- One-shot finale phases; `_voiceSeq` invalidates in-flight completion on exit/pause/dispose.
- Letter ر / runner audio untouched.

## Tests

- `test/unit/seen_clip_audio_test.dart` — Samaka → ItsYourTurn → 2 s → success + SeeYouNextTime; hold until VO ends; no overlap.
- `test/unit/seen_clip_timeline_test.dart` — full run still completes once.
- Letter ر / runner / Path navigation regressions.
- `flutter analyze` on touched libs.

## Simulator / visual evidence

| File | Beat |
|---|---|
| `docs/m3a_frames/08_t13_2_your_turn.png` | «دَوْرُكَ الآن!» + mic (ItsYourTurn hold) |
| `docs/m3a_frames/09_t14_6_success.png` | «ممتاز!» + confetti + check (SeeYouNextTime) |
| `docs/m3a_frames/sim/your_turn.png` | copy of Your Turn frame |
| `docs/m3a_frames/sim/success.png` | copy of success frame |

Timestamped painted frames above are the authoritative Your Turn / success visuals (full-bleed composition matching the Flame game). Live `SA_CLIP=1` wall-clock is ~17 s to success and ~21 s to path exit once real VO plays, so mid-sequence sim grabs are easy to miss; Path 3 completion still returns to the adventure rail.

## Limitations

- The 2 s gate freezes the continuous HTML clock at 13.2 (mic fill still uses `t` near that hold).
- If Samaka is still playing when the clock reaches 12.9, Your Turn VO waits (timeline already clamped below success).
- SeeYouNextTime may keep the success frame past HTML `END = 15.5` until the clip ends.
