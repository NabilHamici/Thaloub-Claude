# Step 7 evidence: «لَوْحَةُ ثَعْلوب السِّحْرِيَّة» (workshop version)

## Files
- **`paint_step7_workshop_simulator_with_audio.mp4`** (192 s): iPhone 17 Pro simulator, launched from the path with `--dart-define=PAINT=1 --dart-define=PAINT_AUTOPLAY=1`.
  - It plays the whole story, the six rounds and the finale, then returns to the path.
  - The audio is the simulator's real output, recorded through BlackHole with a gap-free native recorder (AVAudioEngine).
  - The guide lines are still silent slots, because they are not recorded yet. The letter sounds and all effects are real.
- **`paint_step7_workshop_simulator_log.txt`:** the app log for that run.
  - The story beats in order: drag, strain, slip, tired, explain, meet, demo, demoTap, boardMagic, yourTurn, round0…round5, six flips, finale, alive, bye, done.
  - Every guide slot and every letter sound, each ending through its player's completion event (no fallbacks).
  - Every effect, with its volume and time.
- **`simulator_contact_sheet.png`:** one frame every 6 s of the video.
- **`storyboard/`:** 21 key beats rendered by `test/unit/paint_story_test.dart` (`PAINT_FRAMES=dir`). They include the haul, the stall, the slip, exhaustion, the brow wipe, the demo tap, the board's magic, the backflip mid-air and its landing, a wrong answer, the stages, the simplified choice and the finale.
- **`previous_meadow_version/`:** the first version, before the creative-direction change, kept for comparison.

## Checks on the recorded run
- **Letter sounds:** all 27 played (9 رَ, 10 سَ, 8 مَ) are found in the recorded audio by correlation with the original recordings (match > 0.5).
- **Mix:** in the earlier meadow run, the letter sounds were about 26 dB clearer than the ambience floor. The workshop uses the same mix levels.
- **Cleanup:** the loops fade out at the goodbye.

## Autopilot (simulator only, debug flag)
It taps through the same `tapAt()` code a finger uses:
- **Round 1:** it presses "listen again".
- **Round 2:** it taps one wrong bubble.
- **Round 3:** it waits for the hint.
- **Round 5:** it misses twice, so only the right bubble stays.

This is not a real finger test. Real Flutter taps on the real game widget are covered by `test/widget/paint_touch_test.dart`.

## Open issue (not specific to step 7)
In 2 of 7 simulator runs, both while recording, the game screen was closed by itself and the path then launched step 7 again: once after completion, once during round 4.
- In an instrumented run, the screen's exit and the path's launches were logged with stack traces; that run behaved correctly (one launch, one exit with `true`).
- Widget tests never show it.
- An earlier step-6 simulator run showed the same extra launch after completing.
- It points at the shared path and iris navigation, or at the debug auto-launch in the simulator. The cause is still unconfirmed.
