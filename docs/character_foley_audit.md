# Character animation audio audit (Home polish continuation)

Status as of 2026-12-14. Character dialogue and educational vocabulary are
unchanged: only physical / FX foley. Approved Arabic recordings are untouched.

## Bank

- Code: `lib/character/thaloub_actor/fox_foley.dart` (`ThaloubFoley` / `ThaloubSfx`)
- Assets: `assets/audio/thaloub_sfx/*.m4a`
- Ownership / sources: `assets/audio/thaloub_sfx/CREDITS.md`

## Trigger map

| Moment | Sound | Notes |
|---|---|---|
| Jump / take-off | `fox_jump` | Host games can also call `foley.takeoff()` (runner) |
| Trip after bonk | `fox_fall` | Replaces jump when bonk was < 0.35 s ago |
| Flip | `fox_whoosh` | |
| Soft land | `fox_land_soft` | Tiny settles (`v < 0.22`) stay silent |
| Hard land | `fox_land_big` | Big drop or recent trip |
| Bang / bonk FX | `fox_bonk` | |
| Dizzy stars | `fox_dizzy` | |
| Poof | `fox_poof` | |
| Spark / bulb / hearts | `fox_sparkle` | |
| Confetti | `fox_celebrate` | |
| Foot plant (opt-in) | `fox_step` | Only with `enableFoley(steps: true)` |

Voice guard: silent while `actor.speaking` and for 900 ms after any
`AudioManager` voice start. Respects global sound off.

## Wired per step

| Step | Game | Foley | Steps? | Related non-foley SFX (already credited elsewhere) |
|---|---|---|---|---|
| 1 | `RaClipGame` | yes | yes | — |
| 2 | `ThaloobRunGame` | yes | no (runner cadence) | `GamePlay1/FootSteps.mp3` |
| 3 | `SeenClipGame` | yes | yes | Water: `SeenWaterSfx` → paint bubbles + `join_splash` (CC0) |
| 4 | `SaBalloonGame` | yes | no | Balloon pops in sa pack |
| 5 | `MaIntroGame` | yes | no | `ma_sfx` tiptoe / machinery |
| 6 | `MaFactoryGame` | yes | no | `ma_sfx` |
| 7 | `PaintGame` | yes | no | `paint_sfx` grass steps, pot, brush |
| 8 | `JoinGame` | yes | no | `join_sfx` plank steps, splash |
| 9 | `TrailGame` | yes | no | `trail_sfx` |

## Explicitly out of scope / not invented

- No new Arabic character lines or educational vocabulary recordings.
- Adventure entry / return (`AdventureLaunchRoute`) keeps its existing motion;
  it does not play Thaloub foley.
- UI clicks remain `UiSfx`.

## Gaps still open (honest)

- Ownership: all project audio, including `FootSteps.mp3` and `fox_step`
  (a slice of it), is owned by the project owner (confirmed 2026-12-14).
  Not a licensing blocker.
- Per-performance coverage depends on each scene's actor performances firing
  jump/land/FX events; quiet standing scenes will naturally stay quiet.
- No separate “magical transition” character whoosh beyond flip/`fox_whoosh`
  and existing pack stage whooshes.

## Coverage verification (2026-12-14, static cross-reference)

Every Thaloub performance each step plays was checked for the physical
events foley listens to (jump/land, bang, dizzy, spark, confetti, bulb,
hearts, puff). Performances without such events are talking / pointing /
listening gestures, which stay silent by design.

| Step | Performances with foley events | Silent (gesture) performances |
|---|---|---|
| 1 رَ intro | `scene1Entrance` (bang → fall → thud → dizzy, run-in steps), `sayRa`, `discover`, `celebrate` | anticipate, attentive, earListen, explain, goodbye, listening, yourTurn |
| 2 runner | `victory`; tap jumps via `foley.takeoff()`, landings via `landExternal` | hello, idle, runner (own footsteps) |
| 3 سَ intro | `seenArrive`, `seenHop`, `seenRide`, `seenFish`, `celebrate` | earListen, explain, goodbye, yourTurn |
| 4 balloons | `balloonWow`, `celebrate` | balloonFly (continuous float), balloonPoint, earListen, explain, goodbye, hello |
| 5 مَ intro | `maKnock`, `maLever` | maArrive/maPress/maBanana/maToDoor (game's own `ma_sfx`), earListen |
| 6 factory | `celebrate` | maPush (cart-roll loop), balloonPoint, earListen, explain, goodbye, hello |
| 7 paint | `paintDemo`, `paintDrag`, `paintFlip`, `paintTired`, `discover`, `balloonCheer`, `balloonWow` | paintDab (game brush), balloonPoint, earListen, explain, goodbye, hello, yourTurn |
| 8 bridge | `joinArrive`, `joinHopOn`, `joinPull`, `joinTeeter`, `joinFinale`, `aha`, `balloonCheer`, `balloonWow` | joinCross (plank steps), joinOops (game splash), joinDraw, balloonPoint, explain, goodbye, yourTurn |
| 9 trail | `trailArrive`, `trailRead`, `joinFinale` | paintDab (with `TrailSfx.complete`), balloonPoint, earListen, explain, goodbye, hello, joinOops, yourTurn |

Timing: `test/unit/thaloub_foley_test.dart` proves on the real step 1 intro
that the fall whistle starts on the take-off frame, every landing sound on a
landing frame, and that nothing sounds while a voice line plays.

Optional (not required, needs the owner's ear): a soft balloon-stretch sound
for step 4's `balloonFly` lift; a listening pass over steps 5–9 where foley
now layers with each game's own effects (e.g. step 7 backflip jump + the
game's palette whoosh 0.25 s later).
