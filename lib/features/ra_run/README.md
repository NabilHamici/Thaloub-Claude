# Ra Run — first path gameplay (native Flame)

HTML preview (`assets/games/thaloob_run.html`) is the **design/gameplay reference only**.
Production steps 1–2 run in Flame.

| Scene | Flutter host | Flame game |
|---|---|---|
| S1 letter intro | `ra_clip_screen.dart` | `lib/engines/clip/ra_clip_game.dart` |
| S2 jungle runner | `ra_runner_screen.dart` | `lib/engines/thaloob_run/thaloob_run_game.dart` |

Thaloub: `ThaloobFlameComponent` — same Claude SVG kinematic rig as Home.
Parity checklist: `docs/ra_run_flame_parity.md`.

Path steps 0–1 iris into these screens; success `pop(true)` marks progress.
`ra_html_host.dart` is retained for reference comparison, not used by the path.
