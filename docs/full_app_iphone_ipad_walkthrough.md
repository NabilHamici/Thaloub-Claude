# Full app walkthrough — iPhone and iPad

**Date:** 2026-12-14. Filming storyboard for a **complete product demonstration** on each device, from the Home Screen icon through all nine steps and real gameplay.

This replaces the short 12-clip evidence set as the **thing you film**. Requirement IDs and “not yet proven” notes stay in `final_mvp_evidence_matrix.md`. Tick boxes: `final_mvp_recording_checklist.md`.

**Do not** delete, reset, or overwrite an existing child. Progress is **local to each device** (no cloud sync). Preparing the iPhone does not change the iPad, and the reverse.

---

## What the layouts actually do

Both devices are **landscape only** (`Info.plist`: landscape left/right for iPhone and iPad).

There is **no separate iPad screen tree**. Home, Path, and splash use `DesignStage`: a 1280×720 artboard that **grows on the long side** so the page meets the edges (uniform scale, no stretch).

| Device | Typical landscape shape | What the stage does |
|---|---|---|
| iPhone 17 Pro Max | Wider than 16:9 | Canvas **grows wider**, height stays 720. Extra room is horizontal. |
| iPad (landscape, closer to 4:3) | Narrower than 16:9 | Canvas **grows taller**, width stays 1280. Thaloub, cards, and path get more vertical room. It is not a blown-up iPhone. |

Games are not all the same fit (`GameDesignStage`):

- Step 1 letter intro: **contain** — letterbox bars if the screen is not 16:9.
- Thaloob Run: **expand width** on screens wider than 16:9; contain (letterbox) if narrower. An iPad can show side bars the iPhone does not.
- Other Flame steps use their own stage hosts; expect the iPad frame to differ in margins, not in the nine-step order.

**Not verified on a physical iPad in this inspection.** Simulator “Thaloub iPad Pro 11” can be used to rehearse. Simulator footage is **not** physical-iPad proof. The iPad files below are for a **physical tablet**.

---

## Progress rules that change how you film

Path progress is a **prefix**: step N opens only after steps 0…N−1 are done (`adventure_path_screen.dart`). Locked cards do not launch.

After a **game** step is completed (2, 4, 6, 7, 8, 9), tapping its card again plays the **iris only**. It does **not** re-enter gameplay.

After an **intro** is completed (1, 3, 5), the card **can** be opened again. The replay shows **«تخطّي»** (56 dp, top-right). Tap returns to the **Path**. It does not start the next game.

`QA_UNLOCK_ALL` opens every card out of order, and **only in a non-release build**. Do not use it for these demonstration files. The demo must show real unlocks.

**Consequence:** film each game **during the first play** of a new child. You cannot finish the journey and then go back to re-record Step 2.

Checkpoints: leaving a game mid-way saves a checkpoint. Reopening **resumes** (Step 7 replays the teaching intro, then the saved round). For a clean first introduction, **do not force-quit** until the Step 7 resume take, which is planned on purpose.

---

## Profiles (do not touch the existing child)

On **each** device, before filming:

1. Long-press the **gear** (not the star chip). Short tap only says «للأهل فقط».
2. Solve the sum («للكبار فقط»).
3. **إضافة طفل**. Nickname suggestion: `عرض`. Pick an avatar. Do not tap reset or delete on the old profile.
4. On the new row, tap **العب بهذا الملف**. That only switches who is active. The old child’s stars and checkpoints stay in the database.
5. Confirm Home shows **0** stars (or a new empty path) for `عرض`.

Use `عرض` for the whole walkthrough on that device. The other device needs its **own** `عرض` child (databases are not shared).

P-2 baseline stays **optional** and is **not** part of this walkthrough. Do not reset anyone to film it.

---

## How to split the recording

One sitting per device. **Pause screen recording between files**; do not leave the step or force-quit except where a file says so.

| File | Stops when | Approx. |
|---|---|---|
| `*_01_full_app_journey` | Path is on screen and all nine cards have been shown. **Before** opening Step 1. | 4–6 min |
| `*_02_step_01_02` | Step 2 finished and you are back on the Path with Step 3 available. | 8–14 min |
| `*_03_step_03_04` | Step 4 finished, back on Path. | 8–14 min |
| `*_04_step_05_06` | Step 6 finished, back on Path. | 8–14 min |
| `*_05_step_07_08` | Step 8 finished, back on Path. Includes the Step 7 **resume** take. | 12–20 min |
| `*_06_step_09_completion` | Step 9 meaning payoff done, Path shows the journey complete, then the separate results look. | 10–16 min |

Prefix `IPHONE_` or `IPAD_`. Same actions on both devices.

Supplementary (not inside the child journey):

| File | When |
|---|---|
| `*_S1_adult_results.mov` | After `*_06`, still on `عرض` |
| Step 7 resume is **inside** `*_05`, not a substitute for the first intro |

---

## Quality rules (every file)

- Landscape. Rotation lock on. Do Not Disturb. No calls.
- Media volume up. You must hear voice and effects in the recording.
- Hold the phone/tablet so the **whole stage** is in frame (screen recording does this; if you also use an external camera, do not crop Arabic).
- Readable Arabic, fathas visible, no thumb over Thaloub or the word.
- No real child name. The nickname stays `عرض`.
- Do not long-press the **star chip** (Design Gallery in debug).
- Do not skip an introduction to save time.
- If a notification appears, stop and retake that chapter only — but remember a **finished game cannot be re-entered**. Retake a game only if you have not completed it yet, or start another new child (still do not delete the old one).

---

## 01 — Icon, splash, Home, Path

**File:** `IPHONE_01_full_app_journey.mov` / `IPAD_01_full_app_journey.mov`  
**Start:** App force-quit. Active child is `عرض` (0 steps). Screen recording on, then show the **Home Screen** first.

**Do, in order**

1. Show the official icon (cream tile, fox) on the device Home Screen for a few seconds.
2. Tap it. Do not skip the splash.
3. Let the whole splash play: night background, icon tile, dive into the world, Thaloub greeting, **golden comet**, title **«الفَتْحَة»** with the fatha as the bright mark, then Home.
4. If a profile picker appears («مَن يلعب الآن؟»), tap `عرض` only.
5. Hold on Home: Thaloub on the left, four adventure cards on the right, CTA **«هَيّا نُكْمِل»**, title **مُغامَراتُ الفَتْحَة**. No word «رَسَمَ» on the cards.
6. Tap one **locked** Home card. Thaloub should refuse (soon / «قَريبًا»).
7. Tap **«هَيّا نُكْمِل»**. Wait through the launch into the Adventure Path.
8. Move along the rail until **all nine** cards have been readable: إِسْمَعْ رَ، لُعْبَة رَ، إِسْمَعْ سَ، لُعْبَة سَ، إِسْمَعْ مَ، لُعْبَة مَ، لُعْبَة التَّمْييز، الوَصْل، مَسارُ الصَّوتِ وَالقِراءة. Only Step 1 is open.
9. Stop the recording **on the Path**. Do not open Step 1 yet.

**Audible:** splash sparkle/chord if sound is on; Thaloub on Home.  
**End state:** Path, Step 1 current, `عرض` unchanged otherwise.

On iPad, look for: taller Home (more space under Thaloub / around cards), path rail not cut by the home indicator, Arabic still one line.

---

## 02 — Steps 1 and 2

**File:** `*_02_step_01_02.mov`  
**Start:** Path, `عرض`, Step 1 current. Recording starts here (no second splash).

**Step 1 — إِسْمَعْ رَ**

1. Tap the Step 1 card. There is **no** «تخطّي» on a first visit.
2. Let the **entire** introduction play. Do not press Home.
3. Hear رَ and Thaloub’s teaching. Show his animation, not only the letter.
4. Stay until the intro **finishes by itself** and returns you toward the path / next unlock (completion pops `true`).
5. On the Path, confirm Step 1 done and Step 2 open. Stars increased by one.

**Step 2 — لُعْبَة رَ (Thaloob Run)**

6. Tap Step 2. Let its opening play in full.
7. Show the running world. **Tap to jump** at least twice: one clean jump, one mistimed or wrong landing if the level offers a bounce (no game-over screen).
8. Hear footsteps / music ducking under any voice.
9. Play until the step **completes** and you are back on the Path with Step 3 available.
10. Stop.

**Do not** reopen Step 2 after the star is granted (iris only).

---

## 03 — Steps 3 and 4

**File:** `*_03_step_03_04.mov`  
**Start:** Path, Step 3 current.

**Step 3 — إِسْمَعْ سَ:** full intro, no skip, letter سَ only (no later letters as the lesson). Finish naturally.

**Step 4 — لُعْبَة سَ (balloons):** full entry. Pop at least one **correct** balloon and one **wrong** balloon so both feedbacks are audible. Finish the step. Back on Path, Step 5 open. Stop.

---

## 04 — Steps 5 and 6

**File:** `*_04_step_05_06.mov`  
**Start:** Path, Step 5 current.

**Step 5 — إِسْمَعْ مَ:** full intro.  
**Step 6 — لُعْبَة مَ (factory):** full entry. Catch at least one correct item and one wrong item. Finish. Path shows Step 7 open. Stop.

---

## 05 — Steps 7 and 8 (includes resume — not yet accepted)

**File:** `*_05_step_07_08.mov`  
**Start:** Path, Step 7 current. Volume high.

**A. First visit of Step 7 (لُعْبَة التَّمْييز)** — do not skip

1. Open Step 7.
2. Film the teaching in full, in this order (these are the shipped lines, not new copy):
   - Thaloub hauls the board («هَيّا… هَيّا! ثَقيلَةٌ جِدًّا!», «أوووف… كانَتْ ثَقيلَة!»).
   - Explanation («اُنْظُرْ! هٰذِهِ لَوْحَتي السِّحْرِيَّة…»).
   - Bubbles and letter sounds رَ، سَ، مَ.
   - He demonstrates finding **سَ** and says **«وَجَدْتُها!»**.
   - **«الآنَ دَوْرُك!»** (the line continues «اِسْمَعْ جَيِّدًا… وَالْمَسِ الفُقاعَةَ الصَّحيحَة.»).
3. Play at least one real round: one correct tap and, if you can do it cleanly, one wrong tap.
4. When a region is painted, **force-quit** from the app switcher (this is the only planned kill).

**B. Resume — pending your confirmation on both devices**

5. Start a **new** recording segment in the **same file** if the recorder allows a pause, or keep rolling.
6. Relaunch (splash may play; that is fine). `عرض` is still active.
7. Path → Step 7 again.
8. The teaching introduction must play **again** (board, explanation, letter sounds, «وَجَدْتُها!», «الآنَ دَوْرُك!»), then the **saved round** continues with **painted regions still filled**.
9. This sequence is **not accepted** until you have watched it on the physical iPhone **and** the physical iPad and agree it matches. Do not mark it approved in the matrix from this document alone.
10. Then **finish** Step 7 so Step 8 unlocks. If the resume was wrong, stop and do not pretend the step is signed off; you can still finish the journey for the demo.

**C. Step 8 — الوَصْل (already confirmed in play; still film it)**

11. Open Step 8. Let Thaloub’s introduction play.
12. Drag units **from the right toward the left**.
13. Hold on the joined word: **ر** separate, **سم** joined, fathas visible. Hear the unit sounds.
14. Finish the step. Back on Path, Step 9 open. Stop.

---

## 06 — Step 9, payoff, completion

**File:** `*_06_step_09_completion.mov`  
**Start:** Path, Step 9 current.

**Play**

1. Open **مَسارُ الصَّوتِ وَالقِراءة**. Let the arrival and teaching play (do not skip).
2. Do the guided tracing rounds (finger from the right to the left). Show at least one correct pass and, if the round allows it, one wrong card.
3. Reach the **silent independent read**: word alone, overlay **«دَوْرُكَ الآن!»** (this text is not the Step 7 line). No model audio, no painting yet.
4. Wait until the **green circle with a left arrow** appears under the word (3 seconds of quiet).
5. **Long-press the physical top-right corner** of the screen (invisible 72×72 target, not the gear). This works only in this silent phase.
6. Adult sum → sheet titled **«قراءة باردة»**.
   - Chips: **قرأ وحده** / **بمساعدة** / **لم يقرأ**.
   - **بمساعدة** shows **«ما المساعدة التي قُدّمت؟»**.
   - **حفظ الدليل** is disabled until a chip is chosen.
7. Save. Snackbar **«سُجّلت القراءة لهذا الطفل.»** (or the already-saved line).
8. Saving does **not** start the painting. Tap the **green left arrow**.
9. Film the meaning payoff: Thaloub paints; the picture appears only now.
10. Finish the goodbye until you are back on the Path and the journey reads complete (9/9, stars).
11. Stop this file here **or** continue into the adult screen if you prefer one file. Prefer a separate `*_S1` so the child journey stays watchable alone.

---

## S1 — Adult area and results (supplementary)

**File:** `IPHONE_S1_adult_results.mov` / `IPAD_S1_adult_results.mov`  
**Start:** Home, `عرض` still active, journey complete. Not part of the child story.

1. Short-tap gear → «للأهل فقط» only.
2. Long-press gear → sum → **ملفات الأطفال**.
3. Show both profiles: the original child **untouched**, and `عرض` with 9 stars.
4. Tap **نتائج التعلّم لهذا الطفل**.
5. Scroll evidence, attempts, mastery.
6. Tap **نسخ التقرير (JSON)**.
7. Stop. Paste into Notes later and redact before sharing (`S04` still applies).

Optional, not a pass: **مراجعة بعد ٤٨ ساعة** (transfer word still unavailable — S-1). Do not film **قراءة باردة قبل الخطوة ١** as a required gate (P-2 still open). If the path was already opened, that screen correctly refuses a new baseline.

---

## iPad-only things to watch while filming

Say them out loud or note them after the take if you see them; do not “fix” them during the demo.

- Home cards and Thaloub still on screen together (taller canvas).
- Path cards not clipped by the home indicator or side insets.
- Touch targets still easy to hit (skip circle, continue arrow, gate buttons).
- Step 1 letterbox bars, if present, do not hide Thaloub or the letter.
- Runner: note whether the world is wider or has side bars versus the iPhone take.
- Arabic titles remain RTL and fully on screen.
- Step 7 resume sequence matches the iPhone take. **Pending your sign-off on both.**

---

## What these recordings do not prove

- OFF-01 (Airplane Mode, clean install, release build) — separate run, not these files.
- PERF-01 (profile/release, device matrix) — debug or a casual play is not a performance pass.
- Owner approval of the Step 7 resume until you say so after watching iPhone **and** iPad.
- P-2 mandatory baseline, S-1 transfer words, cloud sync, parent dashboard, G03/G04.
- That simulator footage equals a physical iPad.
