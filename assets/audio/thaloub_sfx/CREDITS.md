# Thaloub character foley: sources, ownership and licences

Ownership: all audio in this project, including these files and
`GamePlay1/FootSteps.mp3`, belongs to the project owner (confirmed
2026-12-14). The Freesound sources below are recorded for traceability.

Every Freesound file below is **Creative Commons 0 (CC0 1.0)**:
<https://creativecommons.org/publicdomain/zero/1.0/>. Licence checked on each
sound's own page on 2026-12-14 while selecting the pack. Authors are credited
although CC0 does not require it. Nothing comes from Lingokids or commercial
games libraries.

Downloaded file: the Freesound HQ MP3 preview. Processing (ffmpeg): mono
44.1 kHz, leading silence removed, short fades, peak-normalised to −1 dBFS,
AAC 96 kbps `.m4a`. Mix levels and triggers: `lib/character/thaloub_actor/fox_foley.dart`.

Speech always wins: these one-shots stay silent while Thaloub speaks and for
~900 ms after any letter / voice recording starts.

| File | Used for | Freesound sound | Author | Licence | Source page | Downloaded from | Edit |
|---|---|---|---|---|---|---|---|
| `fox_jump.m4a` (0.45 s) | Take-off / hop | #882276 “Cartoon Jump” | Qvantor | CC0 1.0 | <https://freesound.org/people/Qvantor/sounds/882276/> | <https://cdn.freesound.org/previews/882/882276_19512113-hq.mp3> | trim |
| `fox_land_soft.m4a` (0.40 s) | Soft landing | #872227 “Soft Impact - Pillow Hit” | KoimeMatsuchiya | CC0 1.0 | <https://freesound.org/people/KoimeMatsuchiya/sounds/872227/> | <https://cdn.freesound.org/previews/872/872227_19256798-hq.mp3> | trim |
| `fox_land_big.m4a` (0.57 s) | Hard landing / fall recovery | #882265 “Cartoon Plop” | Qvantor | CC0 1.0 | <https://freesound.org/people/Qvantor/sounds/882265/> | <https://cdn.freesound.org/previews/882/882265_19512113-hq.mp3> | trim |
| `fox_fall.m4a` (0.75 s) | Trip fall (swanee) | #497093 “FX swanee whistle down.wav” | v0idation | CC0 1.0 | <https://freesound.org/people/v0idation/sounds/497093/> | <https://cdn.freesound.org/previews/497/497093_942821-hq.mp3> | trim |
| `fox_bonk.m4a` (0.63 s) | Head bonk / bang FX | #882289 “Cartoon Bonk Head Hit” | Qvantor | CC0 1.0 | <https://freesound.org/people/Qvantor/sounds/882289/> | <https://cdn.freesound.org/previews/882/882289_19512113-hq.mp3> | trim |
| `fox_dizzy.m4a` (1.08 s) | Dizzy stars | #403002 “classic dizzy take slide whistle.wav” | martian | CC0 1.0 | <https://freesound.org/people/martian/sounds/403002/> | <https://cdn.freesound.org/previews/403/403002_84709-hq.mp3> | trim |
| `fox_whoosh.m4a` (0.80 s) | Flip / aerial whoosh | #427823 “Whoosh #1” | Kinoton | CC0 1.0 | <https://freesound.org/people/Kinoton/sounds/427823/> | <https://cdn.freesound.org/previews/427/427823_2247456-hq.mp3> | trim |
| `fox_poof.m4a` (0.92 s) | Puff / poof FX | #208111 “Poof of Smoke” | Planman | CC0 1.0 | <https://freesound.org/people/Planman/sounds/208111/> | <https://cdn.freesound.org/previews/208/208111_2661585-hq.mp3> | trim |
| `fox_sparkle.m4a` (1.27 s) | Sparkles, hearts, idea bulb | #511485 “cartoon_wink_magic_sparkle.wav” | MLaudio | CC0 1.0 | <https://freesound.org/people/MLaudio/sounds/511485/> | <https://cdn.freesound.org/previews/511/511485_6890478-hq.mp3> | trim |
| `fox_celebrate.m4a` (1.76 s) | Confetti celebration | #715067 “achievement-sparkle” | SkySpeira | CC0 1.0 | <https://freesound.org/people/SkySpeira/sounds/715067/> | <https://cdn.freesound.org/previews/715/715067_7155498-hq.mp3> | trim |

## Footstep one-shot (project-owned audio)

| File | Used for | Source | Ownership | Edit |
|---|---|---|---|---|
| `fox_step.m4a` (0.24 s) | Optional plant footsteps (`enableFoley(steps: true)`) | Slice of `assets/GamePlay1/FootSteps.mp3` (asset id `GamePlay1.FootSteps`, also the jungle runner's footsteps) | Owned by the project owner (confirmed 2026-12-14); manifest status `owned` | 150–390 ms excerpt, mono 44.1 kHz, −1 dBFS, AAC |
