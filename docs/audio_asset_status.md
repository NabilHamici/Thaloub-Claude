# Audio and asset approval status

For the client and the audio/pedagogy reviewers. Source of truth:
`assets/content/asset_manifest.json` (regenerate with
`python3 tool/gen_content_packs.py`). Stage 6, 2026-12-14.

## Totals (manifest)

| Type | Files |
|---|---|
| voice | 138 |
| sfx | 72 |
| art | 37 |
| font | 7 |
| licence (OFL font licences) | 7 |
| phoneme (رَ، سَ، مَ) | 3 |
| music | 1 |
| **total** | **265** |

Approval status: **261 `pending_review`**, 4 `placeholder`
(`assets/audio/ui/placeholder_ui_*.wav`). No approval is recorded in the
repository; the client must record approvals (PDF p26 `approvalStatus`).
SFX credits: `assets/audio/{ma,paint,join,trail}_sfx/CREDITS.md`. Fonts:
SIL OFL texts are bundled in `assets/fonts/`.

## Policy checks in code (tests)

- One speech channel, no overlap (AUDIO-01): `VoiceLineDirector`,
  `AudioManager.playIntroVoice` supersedes; tests assert ≤ 1 line in flight.
- Music ducks under speech (p27): steps 2 and 4 (`music_ducking_test`),
  steps 5–9 (their sound tests). Steps 1 and 3 have no music bed.
- Preload (p27): the pack's letter recordings are loaded during the iris
  transition into every step; bounded, never blocks (`audio_preload_test`).
- Failure never freezes: every voice line has a fallback timer; missing
  files play as silent timed slots (`MaFactory06_CatchCube_3.m4a` was never
  delivered).
- FTH-01 vocabulary: 20 recordings carrying example words or removed rounds
  are never played (`fth01_vocabulary_policy_test`): JustLikeRacama,
  FTH-01-WORD-RASAMA (Step 1 legacy), JustLikeSamaka, SaBalloon11–17,
  MaIntro07_Mawza, MaFactory09–17. They stay in the bundle (not deleted).

## Needs a human (not verified, not changed)

| Recording | Played at | Why |
|---|---|---|
| `assets/GamePlay4/MaIntro08_SayIt.m4a` | Step 5 after the third «مَ» (`ma_intro_game.dart:492`) | Recorded for the banana version; confirm it does not name «مَوْزَة» |
| `assets/GamePlay4/MaFactory18_Goodbye.m4a` | Step 6 finale (`ma_factory_game.dart:918`, and `:372` on restore) | Same |
| `assets/GamePlay5/Paint03_Explain.m4a` | Step 7 intro | Says «نَرْسُمُ عَلَيْها بِالأَصْوات» (target-word root before measurement); no approved replacement exists — a new specialist-approved recording is required (D-VOCAB-06) |
| `assets/GamePlay4/MaFactory06_CatchCube_3.m4a` | Step 6 third catch | Never delivered (silent slot) |

## Changes on 2026-12-14

- Step 3: water sounds as سَ comes out of the pond — a quiet bubbling bed
  and rising bubbles at the peek, a splash at the burst (was the UI
  placeholder pop), ducked under speech. Existing CC0 files reused:
  `paint_loop_pot_bubbles`, `paint_bubbles_rise`, `join_splash`.
- Step 9: letter recordings never overlap: each starts after the previous
  file has ended, with ≥ 0.3 s between voices, for finger reading and for
  the read-back; follow-up lines wait for the read-back to end.
- سَ in games 7–8: investigated, no technical defect; human decision
  needed (H-6 in `docs/stage6_remaining_work.md`).

## Timing markers (p27)

Every speech recording now has measured voice onset/offset markers in the
manifest (`voiceOnsetMs`, `voiceOffsetMs`, ffmpeg silencedetect −35 dB);
pack letters carry them and step 9's letter sequencing uses them. Other
story beats still wait on line completion plus fixed delays (`_later(...)`).
Partial (requirement #27).
