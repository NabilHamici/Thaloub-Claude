# Stage 6 — device verification matrix and test plan

For the QA tester running hardware checks. PDF p29 §12 (device matrix,
PERF-01 in profile/release), p6 (Definition of Done). Stage 6 and closing phase, 2026-12-14.

## Matrix and status

| Device (PDF §12.1) | Model / OS | Status |
|---|---|---|
| iOS simulator | iPhone 17 Pro, iOS (Xcode 27.2) | Resume checks run (see below); debug build only |
| iPad simulator | "Thaloub iPad Pro 11" (available) | Not run in Stage 6 |
| Physical iPhone | — | **Not run** |
| Physical iPad (tablet landscape) | — | **Not run** |
| Android economy phone | to be chosen by the client (PDF: before delivery contract) | **Not run** |
| Android mid-range phone | to be chosen | **Not run** |
| Android tablet landscape | to be chosen | **Not run** |

Nothing in this document claims a physical-device result.

## Build to test

- Android: `flutter build apk --release` (see `docs/build_and_release.md`);
  install with `adb install -r build/app/outputs/flutter-apk/app-release.apk`.
  Performance must be measured in release or `flutter run --profile`, never
  debug (p29).
- iOS: `flutter build ios --release` + Xcode archive with the client's
  signing team, or `flutter run --profile -d <device>`.

## Tests to run on every device

Record device, OS, build, date, tester, pass/fail, notes, video if possible.

1. **OFF-01 Airplane Mode from a clean install.** Uninstall; enable Airplane
   Mode (Wi-Fi off too); install; launch; play steps 1–9 to the end; check
   all audio plays and the final star count is 9. Pass: no network prompt,
   no missing asset, no stall.
2. **SAVE-01 force close in every engine.** For steps 2, 4, 6, 7, 8, 9: play
   to mid-round (after at least one correct answer); force-close from the
   app switcher; relaunch; reopen the step. Pass: the round, caught items
   and world state are restored; no reward twice. Also: force-close during a
   letter intro (1, 3, 5) — expected: the intro restarts (documented).
3. **REWARD-01.** Replay a finished step; the star count does not increase.
4. **AUDIO-01.** Tap the replay/sound control rapidly 10× in steps 7 and 9;
   only one instructional voice is ever audible.
5. **TAP-01.** Double-tap a bubble/card rapidly; the attempt log (adult QA
   export or DB) shows one attempt.
6. **AR-01.** Screens of steps 8 and 9 and the cold read: «رَسَمَ» shows
   ر separate, سم joined, every fatha visible; compare with
   `test/golden/goldens/arabic_shaping_cases.png`. Check «دَفَعَ، وَقَفَ،
   أَكَلَ، مَسَكَ، يَ» via the debug font screen if needed.
7. **UI-01 touch targets and layout.** Phone landscape and tablet landscape:
   every button ≥ 48 dp, nothing cut by notches/safe areas, Thaloub never
   covers the letter in teaching moments (steps 1, 3, 5, 8, 9).
8. **PERF-01.** Profile/release build; DevTools performance overlay or
   `flutter run --profile --trace-skia`: steps 2 (runner) and 8 (Al-Wasl
   drag + morph). Pass: no visible stutter; record frame times (p90/p99)
   and jank count on each device.
9. **OBS-01.** A child tapping the gear does not open the adult area; the
   adult gate (long-press + sum) opens it.
10. **Cold read order (D-VOCAB-05).** New child: adult runs the baseline
    before the child taps «هَيّا نُكْمِل»; it saves. Another new child: open
    the path first, then the adult area → baseline blocked.
11. **48-hour review.** Finish step 9; adult area → «مراجعة بعد ٤٨ ساعة»
    shows the due time; set the device clock forward 48 h (or wait); score
    رَ، سَ، مَ; reopen → completed, not repeated.
12. **Session length (p3, p7).** Time a first-time child (or tester at child
    pace) through all nine steps; PDF target 6–9 min per session. Note: the
    nine-step journey is longer than one PDF session; record per-step times.
13. **Intro length (p8, p27).** Time steps 1, 3, 5 from first frame to «دَوْرُكَ
    الآن»; PDF 15–22 s. Host estimate for step 1 end-to-end: ≈ 24 s
    (includes the child's turn and goodbye).
15. **Independent reading (step 9).** After round 4 the word appears alone
    with «دَوْرُكَ الآن!», silent for at least 3 s, then a ◀ button. Check no
    sound, no hint, no painting. An adult: long-press the top-right corner,
    answer the sum, score 0/1/2; the score is saved once; then the painting.
16. **Intro replay.** After finishing step 1, tap its card: the intro plays
    with a skip button (≥ 48 dp); skip returns to the path, no new star. A
    new child: no skip button.
17. **Exit guard.** In each game one tap on home only shows a ring; a second
    tap within 2 s leaves. Check that children do not leave by accident.
14. **Human listening.** `MaIntro08_SayIt.m4a`, `MaFactory18_Goodbye.m4a`:
    confirm no «مَوْزَة» (see `docs/audio_asset_status.md`).

## Simulator evidence (Stage 6)

Two-process resume checks (`integration_test/step{N}_resume_{1,2}_test.dart`,
run with `--no-uninstall` so the app data survives between the two runs):
logs in `docs/stage6_evidence/`. Results are listed in
`docs/stage6_compliance_audit.md` §QA.
