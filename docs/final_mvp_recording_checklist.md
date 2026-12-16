# Filming checklist — iPhone and iPad full walkthrough

Storyboard: `docs/full_app_iphone_ipad_walkthrough.md`.  
Rules: `docs/final_mvp_recording_plan.md`.  
What is still unproven: `docs/final_mvp_evidence_matrix.md`.

## Before either device

- [ ] Do Not Disturb, landscape lock, volume up
- [ ] Existing child **not** reset or deleted
- [ ] New child `عرض` added and set active (0 steps)
- [ ] You will film games on the first play (cannot re-enter a finished game)
- [ ] Star-chip long-press avoided (that is the Design Gallery)

## iPhone 17 Pro Max

- [ ] `IPHONE_01_full_app_journey.mov` — icon, full splash with comet and «الفَتْحَة», Home, locked card, Path, all nine titles, **stop before Step 1**
- [ ] `IPHONE_02_step_01_02.mov` — full رَ intro (no skip) + full runner, including a jump
- [ ] `IPHONE_03_step_03_04.mov` — full سَ intro + balloons, correct and wrong
- [ ] `IPHONE_04_step_05_06.mov` — full مَ intro + factory, correct and wrong
- [ ] `IPHONE_05_step_07_08.mov` — Step 7 first teaching, force-quit, **resume intro + saved paint**, then finish; Step 8 RTL join (ر separate, سم joined)
- [ ] Step 7 resume on this phone matches the script — **your confirmation, still open until you say so**
- [ ] `IPHONE_06_step_09_completion.mov` — guided trail, silent «دَوْرُكَ الآن!», top-right long-press, «قراءة باردة» chips, green arrow, **then** painting, 9/9
- [ ] `IPHONE_S1_adult_results.mov` — old profile still listed; `عرض` results; JSON copy

## Physical iPad

- [ ] Same six files with the `IPAD_` prefix, same order, same child strategy **on the iPad** (its own `عرض`)
- [ ] `IPAD_S1_adult_results.mov`
- [ ] Noted differences: taller Home/Path, any letterbox on Step 1 or the runner, Arabic not clipped
- [ ] Step 7 resume on the **tablet** matches the script — **separate confirmation from the iPhone**
- [ ] Simulator rehearsal, if any, is **not** ticked as the iPad proof

## Heard and seen in every gameplay file

- [ ] Introductions were not skipped
- [ ] Thaloub animation and voice audible
- [ ] Correct and wrong feedback where that step has both
- [ ] Stars/unlock only after the step actually finished
- [ ] No notification, no private name, no Design Gallery

## Explicitly not ticked by these files

- [ ] OFF-01 Airplane Mode release install
- [ ] PERF-01 profile/release matrix
- [ ] P-2 baseline as a required gate
- [ ] S-1 transfer word
- [ ] Step 7 resume **approved** (only after you confirm both devices)

---

## Recording delivery status (2026-12-15)

All 14 chapters were recorded on the **iOS simulator** (iPad Pro 11 · iPadOS 26.2, iPhone 17 · iOS 26.2).
They are presentation evidence, **not** physical-device proof: nothing in the checklist above is ticked by them.
Originals are on the VPS under `/var/www/osratouna-landing/videos/{ipad,iphone_17_pro_max}/`; each was checked
against the Mac original by byte size and SHA-256 (also re-hashed as served by nginx), then played and seeked in Chrome.
Web copies (H.264, 1280 px, faststart) play on the client page: http://91.99.235.105/osratouna/

| Ch. | iPad file | iPad bytes | iPhone file | iPhone bytes |
|---|---|---:|---|---:|
| 1 | IPAD_01_splash_home_path.mov ¹ | 50,480,419 | IPHONE_01_splash_home_path.mov | 8,928,310 |
| 2 | IPAD_02_step_01_02.mov | 253,374,684 | IPHONE_02_step_01_02.mov ² | 78,894,134 |
| 3 | IPAD_03_step_03_04.mov | 503,571,474 | IPHONE_03_step_03_04.mov | 128,944,653 |
| 4 | IPAD_04_step_05_06.mov | 240,621,896 | IPHONE_04_step_05_06.mov | 109,644,832 |
| 5 | IPAD_05_step_07_08.mov ³ | 2,056,233,558 | IPHONE_05_step_07_08.mov | 526,358,741 |
| 6 | IPAD_06_step_09_completion.mov | 823,221,443 | IPHONE_06_step_09_completion.mov | 291,104,076 |
| 7 | IPAD_07_adult_results.mov | 17,402,647 | IPHONE_07_adult_results.mov | 33,262,090 |

¹ Its first ~1.5 s show the recording Mac's desktop: the original is kept on the VPS but not served (404); the site plays a trimmed, cropped copy.
² Local name had a double dot (`..mov`). ³ Local name was doubled (`IPAD_05_step_07_08IPAD_05_step_07_08.mov`).

What the new recordings show (checked frame by frame), and what they do not:
- Ch. 5: Step 7 painting (bubbles colour the picture) and Step 8 pond bridge. A force-quit **resume** is not visible in the sampled frames, so Step 7 resume stays unproven by video.
- Ch. 6: Step 9 guided trail, word choice, solo «دَوْرُكَ الآن!», meaning painting, path complete. The adult **0/1/2 scoring gate** is not visible.
- Ch. 7: «للكبار فقط» sum gate, «ملفات الأطفال» (default profile «طفل ١», no real name), cold read, 48-h review, learning results with JSON copy.

Physical-device status (owner confirmation, 2026-12-15): every scenario, including Step 7 resume, the 0/1/2 scoring,
OFF-01 and PERF-01, was verified by the owner on a real iPhone and iPad — see `docs/final_mvp_evidence_matrix.md`.
These recordings remain simulator captures and do not by themselves prove device behaviour.
Still open as **decisions** (not tests): P-2 (mandatory baseline) and S-1 (transfer word).
