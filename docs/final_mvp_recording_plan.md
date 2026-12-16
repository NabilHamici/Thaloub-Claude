# Recording plan — rules for the full product demo

**Date:** 2026-12-14.

The films you make are specified in **`docs/full_app_iphone_ipad_walkthrough.md`**: one complete iPhone 17 Pro Max walkthrough and one complete physical-iPad walkthrough, each split into six chapters plus an adult-results extra.

This file keeps the rules those chapters must obey. The requirement table stays in `final_mvp_evidence_matrix.md`. The tick list is `final_mvp_recording_checklist.md`.

The earlier 12-clip “evidence only” schedule is **not** the filming plan anymore.

---

## Profiles

- Progress is stored **on that device only**. iPhone and iPad each need their own evidence child.
- Add a child named `عرض` from **long-press gear → sum → إضافة طفل → العب بهذا الملف**.
- **Do not** reset, delete, or overwrite the existing child.
- Do not use `QA_UNLOCK_ALL`. Cards open in order. Finished **games** cannot be re-entered (iris only). Finished **intros** (steps 1, 3, 5) can be reopened; **«تخطّي»** pops back to the Path and does not start the next game.
- Film each game on the **first** play. Pause the recorder between chapter files; do not force-quit except the planned Step 7 resume inside chapter 05.

## P-2 baseline

Still an **open product decision**. Adult-started and **optional**. It is **not** a mandatory acceptance item and is **not** a chapter of the walkthrough. Do not wipe a profile to record it.

## Step 7 resume

Chapter `*_05` includes a force-quit and relaunch. The recording must show the full teaching again (board, explanation, letter sounds, **«وَجَدْتُها!»**, **«الآنَ دَوْرُك!»**) and then the saved round with paint kept.

**Not accepted** until you confirm that sequence on the **physical iPhone and the physical iPad**. Code existing is not approval.

## Step 9 score (production UI)

Only during the silent read (`«دَوْرُكَ الآن!»` — different text from Step 7):

1. Long-press the **top-right 72×72** target (not the gear).
2. Sum dialog **«للكبار فقط»**.
3. Sheet **«قراءة باردة»** with **قرأ وحده / بمساعدة / لم يقرأ** and **حفظ الدليل**.
4. Painting starts only after the **green left arrow** (shown after 3 quiet seconds; the clock pauses while the sheet is open).

## Step 1 skip

Only on a **replay** after the intro is already done. Label **«تخطّي»**. Tap **returns to the Path**. It does not enter Thaloob Run. The walkthrough’s first visit must **not** show this button.

## Layout

Landscape only. iPhone stage grows **wider** than 1280×720. iPad landscape stage grows **taller**. Not the same framing. Step 1 may letterbox. See the walkthrough for what to watch on iPad.

A physical iPad was **not** attached for this inspection. Simulator “Thaloub iPad Pro 11” is rehearsal only.

## OFF-01 and PERF-01

Not these videos.

| ID | Build | Conditions | Pass | Status |
|---|---|---|---|---|
| OFF-01 | Release install, not debug | Uninstall, Airplane Mode, Wi‑Fi off, then full FTH-01 | No network prompt, no missing asset | Not passed |
| PERF-01 | `--profile` or release | At least iPhone; iPad and Android still required by the PDF matrix | No obvious stutter on steps 2 and 8; note frame times if captured | Not passed |

## Privacy and gallery

Nickname `عرض` only. Do not long-press the star chip (Design Gallery). Volume up. Do Not Disturb.
