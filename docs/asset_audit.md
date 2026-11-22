# Asset audit — audio from older project (`Baby`)

> **Source path note:** `~/Desktop/Baby cursor` was **not found**. Audited instead: **`~/Desktop/Baby`** (Flutter/Osratouna older build with `assets/audio/`).  
> Read-only audit. Nothing was modified, moved, copied, or deleted.  
> Context reference: `OSRATOUNA PROJECT CONTEXT.md` §12 (audio policy) and §5 (naming).

**Also seen (not under Baby):** `~/Desktop/Audio/` contains `FirstQ.m4a`, `SecondQ.m4a`, `ThirdQ.m4a` (~67–84 s each, 48 kHz mono AAC). These look like interview/Q&A takes, **not** letter pedagogy. Excluded from §12 mapping unless you confirm they belong.

---

## 1. Audio inventory (every file)

Loudness = peak / RMS in dBFS after mono decode. Problems are automated heuristics (clipping ≥0.05% near full-scale; silence start ≥0.35 s / end ≥0.45 s; elevated noise floor).

| Path (under `~/Desktop/Baby/`) | Format | Duration | Sample rate | Channels | Peak / RMS (approx.) | Problems |
|---|---|---|---|---|---|---|
| `assets/audio/AllLettersCollected.m4a` | m4a/aac | 3.73 s | 48000 | 1 | −6.6 / −20.8 | — |
| `assets/audio/Game1Completed.m4a` | m4a/aac | 5.91 s | 48000 | 1 | −7.2 / −21.0 | — |
| `assets/audio/Game3Completed.m4a` | m4a/aac | 5.12 s | 48000 | 1 | −8.5 / −21.4 | — |
| `assets/audio/Game3Correct.m4a` | m4a/aac | 3.09 s | 48000 | 1 | −8.8 / −22.2 | — |
| `assets/audio/Game3Instruction.m4a` | m4a/aac | 2.41 s | 48000 | 1 | −8.6 / −20.2 | — |
| `assets/audio/Game3Intro.m4a` | m4a/aac | 3.37 s | 48000 | 1 | −8.3 / −20.9 | — |
| `assets/audio/Game3JoiningLesson.m4a` | m4a/aac | 5.01 s | 48000 | 1 | −8.1 / −20.8 | — |
| `assets/audio/Game3LetterMeem.m4a` | m4a/aac | 1.04 s | 48000 | 1 | −9.8 / −20.2 | — |
| `assets/audio/Game3LetterRa.m4a` | m4a/aac | 1.04 s | 48000 | 1 | −11.3 / −22.6 | quieter than siblings (~2–3 dB) |
| `assets/audio/Game3LetterSeen.m4a` | m4a/aac | 1.04 s | 48000 | 1 | −8.2 / −21.2 | — |
| `assets/audio/Game3PlaceLetter.m4a` | m4a/aac | 2.82 s | 48000 | 1 | −9.7 / −22.8 | — |
| `assets/audio/Game3TryAgain.m4a` | m4a/aac | 2.39 s | 48000 | 1 | −9.6 / −22.5 | — |
| `assets/audio/Game3WordReveal.m4a` | m4a/aac | 1.73 s | 48000 | 1 | −9.5 / −23.1 | — |
| `assets/audio/Game4BlendWord.m4a` | m4a/aac | 1.04 s | 48000 | 1 | −10.3 / −21.6 | — |
| `assets/audio/Game4Completed.m4a` | m4a/aac | 4.93 s | 48000 | 1 | −7.8 / −22.2 | — |
| `assets/audio/Game4Encouragement.m4a` | m4a/aac | 4.46 s | 48000 | 1 | −7.3 / −20.7 | — |
| `assets/audio/Game4IndependentPrompt.m4a` | m4a/aac | 4.31 s | 48000 | 1 | −7.2 / −21.5 | — |
| `assets/audio/Game4Intro.m4a` | m4a/aac | 3.78 s | 48000 | 1 | −8.7 / −20.6 | — |
| `assets/audio/Game4TraceInstruction.m4a` | m4a/aac | 5.10 s | 48000 | 1 | −7.6 / −20.2 | — |
| `assets/audio/GoodHero.m4a` | m4a/aac | 1.22 s | 48000 | 1 | −8.6 / −21.7 | — |
| `assets/audio/LetsStart.m4a` | m4a/aac | 1.79 s | 48000 | 1 | −8.0 / −20.4 | elevated noise floor; noisy head |
| `assets/audio/LetterIntro.m4a` | m4a/aac | 5.40 s | 48000 | 1 | −7.6 / −21.4 | — |
| `assets/audio/LetterM.m4a` | m4a/aac | 3.86 s | 48000 | 1 | −8.7 / −20.5 | long for a pure phoneme (likely phrase) |
| `assets/audio/LetterR.m4a` | m4a/aac | 2.54 s | 48000 | 1 | −9.4 / −22.2 | ~0.30 s lead-in; likely phrase not isolated رَ |
| `assets/audio/LetterS.m4a` | m4a/aac | 4.97 s | 48000 | 1 | −7.7 / −22.7 | long for a pure phoneme (likely phrase) |
| `assets/audio/MapVoice.m4a` | m4a/aac | 2.09 s | 48000 | 1 | −9.0 / −23.4 | — |
| `assets/audio/OhTryAgain.m4a` | m4a/aac | 2.09 s | 48000 | 1 | −7.8 / −19.9 | — |
| `assets/audio/PickUpM.m4a` | m4a/aac | 2.45 s | 48000 | 1 | −8.5 / −21.0 | — |
| `assets/audio/PickUpR.m4a` | m4a/aac | 1.66 s | 48000 | 1 | −8.4 / −21.3 | — |
| `assets/audio/PickUpS.m4a` | m4a/aac | 2.90 s | 48000 | 1 | −7.4 / −21.1 | — |
| `assets/audio/Qalem.m4a` | m4a/aac | 2.09 s | 48000 | 1 | −8.2 / −20.1 | mild elevated noise floor |
| `assets/fail.m4a` | m4a/aac | 3.02 s | 44100 | **2** | −2.5 / −20.5 | **long silence start 0.74 s + end 1.77 s**; stereo vs pack mono |
| `assets/success.m4a` | m4a/aac | 3.02 s | 44100 | **2** | −4.1 / −18.7 | stereo; used as “SFX pop” in old map — too long for short SFX |
| `assets/packs/fatha_2_0_0/audio/FTH-01-INTRO-VO.wav` | wav/pcm_s16le | **0.35 s** | **22050** | 1 | −16.5 / −19.5 | **unusable placeholder** (noise-only, wrong rate/length) |

**Totals:** 34 audio files. No hard clipping detected on the VO set. Most speech is clean mono AAC @ 48 kHz, peaks roughly −7 to −11 dBFS.

---

## 2. Map to §12 slots

Proposed target names follow §5 (`FTH-01-…`). **No files were renamed.**

| §12 slot | Best candidate(s) in Baby | Proposed pack name | Notes |
|---|---|---|---|
| Letter رَ (fatha) | **Primary:** `Game3LetterRa.m4a` (~1.04 s). Alt phrase: `LetterR.m4a` | `FTH-01-LTR-RA.wav` (or keep `.m4a` until normalize) | Old code also maps `LetterR` → رَ. Prefer short clip for Sound Trail / discrimination. **Human confirm fatha is clear.** |
| Letter سَ | **Primary:** `Game3LetterSeen.m4a`. Alt: `LetterS.m4a` | `FTH-01-LTR-SA.*` | Same as above |
| Letter مَ | **Primary:** `Game3LetterMeem.m4a`. Alt: `LetterM.m4a` | `FTH-01-LTR-MA.*` | Same as above |
| Word رَسَمَ | `Game4BlendWord.m4a` (~1.04 s); also `Game3WordReveal.m4a` (1.73 s, may be phrase) | `FTH-01-WORD-RASAMA.*` | Confirm content is the blended word, once, without meaning lecture |
| Intro | `LetterIntro.m4a` (general); `Game3Intro.m4a` / `Game4Intro.m4a` (engine-specific); `LetsStart.m4a` | `FTH-01-INTRO-VO.*` | Do **not** use pack `FTH-01-INTRO-VO.wav` (placeholder) |
| Turn («دَوْرُكَ الآن») | `Game4IndependentPrompt.m4a` (best semantic match from name/use) | `FTH-01-TURN.*` | Needs content listen-check |
| Hint | No dedicated “hint” file. Closest: `Game3PlaceLetter.m4a`, `Game3Instruction.m4a`, `PickUpR/S/M.m4a` | `FTH-01-HINT.*` | **Missing as a true hint line** |
| Success | `GoodHero.m4a`, `Game3Correct.m4a`, `AllLettersCollected.m4a`, `Game1Completed.m4a` / `Game3Completed` / `Game4Completed` | `FTH-01-SUCCESS.*` (+ optional `…-COMPLETE-*`) | Prefer short success VO; completed lines are long |
| Neutral retry | `OhTryAgain.m4a`, `Game3TryAgain.m4a` | `FTH-01-RETRY.*` | Good fit for “no punishment” tone **if** wording is gentle Arabic |
| SFX | `success.m4a` (misused as pop), `fail.m4a` | `FTH-01-SFX-POP.*`, `FTH-01-SFX-OOPS.*` | **Need short dedicated SFX**; current files are long / silent-padded |
| Music bed | — | `FTH-01-MUSIC-BED.*` | **Missing entirely** |

### Extra VO (useful, not a §12 named slot)

| File | Likely use | Proposed name |
|---|---|---|
| `MapVoice.m4a` | Fatha path / map | `FTH-01-MAP-VO.*` |
| `Game3JoiningLesson.m4a` | Wasl pedagogy | `FTH-01-WASL-LESSON.*` |
| `Game4TraceInstruction.m4a` | Sound Trail guide | `FTH-01-TRAIL-GUIDE.*` |
| `Game4Encouragement.m4a` | Soft celebrate | `FTH-01-ENCOURAGE.*` |
| `PickUpR/S/M.m4a` | Runner collect prompts | `FTH-01-PICKUP-RA/SA/MA.*` |
| `Qalem.m4a` | Pencil/brush prop cue | `FTH-01-PROP-QALEM.*` |
| `AllLettersCollected.m4a` | Quota met | `FTH-01-QUOTA-DONE.*` |

---

## 3. Missing vs §12 / unusable

### Missing (required by §12, not present as usable dedicated assets)

1. **Music bed** — none.
2. **Short SFX set** (pop, collect, soft miss, star) — only long stereo `success`/`fail`.
3. **Dedicated hint line** after 2 wrongs / idle — not clearly present.
4. **Clean isolated phonemes** confirmed as رَ / سَ / مَ with fatha only — short Game3 clips are best candidates but **not ear-verified here**.
5. **Production intro VO** matching pack ID — existing `FTH-01-INTRO-VO.wav` is a stub.

### Unusable / do not ship as-is

| File | Why |
|---|---|
| `assets/packs/fatha_2_0_0/audio/FTH-01-INTRO-VO.wav` | 0.35 s, 22.05 kHz, noise-like; not human VO |
| `assets/fail.m4a` | ~2.5 s of silence padding; stereo; weak as neutral retry SFX |
| `LetterR/S/M.m4a` as sole phoneme sources | Durations suggest full sentences; OK for clip intros, weak for Sound Trail unit hits |
| Fixture reuse of LetterR/S/M for ك/ش in old `audio_map.json` | Wrong pedagogy; do not copy that mapping |

### Format / loudness inconsistencies to fix on import (later)

- VO pack is **mono 48 kHz AAC**; `success`/`fail` are **stereo 44.1 kHz**.
- `Game3LetterRa` is a few dB quieter than Seen/Meem.
- Prefer normalizing to one format (recommend WAV 48 kHz mono, −3 to −6 dBTP peaks, consistent loudness) when copying into `assets/packs/fatha_1_0_0/`.

---

## 4. Other (non-audio) assets in Baby — brief

Present under `assets/` but **out of scope for reuse as production Thaloob** (old webp/jpeg/mp4 placeholders; client SVG set in File 2 replaces character art):

- Character motion stubs: `thaloub.webp`, `thaloub_idle.webp`, `thaloub_hearing.webp`, `thaloub_running.webp`, `thaloub_success.webp`, plus `Fail.mp4` / `success.mp4` / `thaloub.mp4` and similarly named files under `assets/audio/` (`ThaloubHearing.mp4`, `ThaloubRunning.mp4`).
- UI imagery: `adventure_background.jpeg`, `map.jpeg`, `Icons/*`, `3dgirl.jpg`, `ThaloubSuccess.jpg`.
- Fonts: `Cairo.ttf`, `ReemKufi.ttf` (evaluate separately for harakat QA; not §12 audio).
- Content pack JSON under `assets/packs/` uses old **A1–A4** IDs (superseded by S1–S9 in context §15) — **do not reuse structure without rewrite**.

---

## 5. Code ideas worth knowing (≤5 lines; do not reuse code)

1. Old `AudioManager` already enforces **one speech channel** via a generation counter + stop-before-play (`lib/core/audio/audio_manager.dart`) — keep the *idea*, rewrite cleanly.  
2. Content was partly data-driven (`audio_map.json` keys like `FTH-01-LTR-RA`) — good pattern; their fixture remaps letters incorrectly.  
3. Engine VO was hardcoded in `wasl_voices.dart` / `sound_trail_voices.dart` — avoid that; load from ContentPack.  
4. Old build used Whisper/ASR on Sound Trail — **forbidden in MVP** (§2).  
5. Pack layout `assets/packs/fatha_*` + manifest is the right shape; IDs must move to `S1…S9` / `fatha_1_0_0`.

---

## 6. Naming map (proposal only)

| Original | Proposed under `assets/packs/fatha_1_0_0/audio/` |
|---|---|
| `Game3LetterRa.m4a` | `FTH-01-LTR-RA.m4a` (or `.wav` after normalize) |
| `Game3LetterSeen.m4a` | `FTH-01-LTR-SA.*` |
| `Game3LetterMeem.m4a` | `FTH-01-LTR-MA.*` |
| `LetterR/S/M.m4a` | `FTH-01-CLIP-RA/SA/MA-PHRASE.*` (clip steps, not trail units) |
| `Game4BlendWord.m4a` | `FTH-01-WORD-RASAMA.*` |
| `LetterIntro.m4a` | `FTH-01-INTRO-VO.*` |
| `Game4IndependentPrompt.m4a` | `FTH-01-TURN.*` |
| `OhTryAgain.m4a` | `FTH-01-RETRY.*` |
| `GoodHero.m4a` / `Game3Correct.m4a` | `FTH-01-SUCCESS.*` / `FTH-01-SUCCESS-SHORT.*` |
| `success.m4a` | only if trimmed → `FTH-01-SFX-SUCCESS.*` (else replace) |
| *(missing)* | `FTH-01-HINT.*`, `FTH-01-MUSIC-BED.*`, short `FTH-01-SFX-*` |
