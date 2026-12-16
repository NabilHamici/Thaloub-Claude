# Step 7 with the 22 real guide recordings

## Videos
- **`paint_step7_voices_simulator_clean.mp4`:** iPhone 17 Pro simulator, `--dart-define=PAINT=1 --dart-define=PAINT_AUTOPLAY=1`, with the simulator's real audio.
  - No outside touches during the run.
  - All 22 distinct guide recordings play, 29 plays in total (prompts, praise, the wrong-answer line and line 15 repeat by design).
  - Every one ends through its player's completion event; none was cut short.
  - All 29 guide plays and all 27 letter-sound plays are found in the recorded audio by correlation with the original files (match > 0.5).
  - The hint (line 16) fires after the quiet spell in round 3.
- **`paint_step7_voices_simulator_with_real_clicks_round3.mp4`:** an earlier take in which round 3 was played with real mouse clicks in the Simulator window, which iOS delivers as touches.
  - The clicks pressed "listen again" twice, gave a wrong رَ and a wrong سَ (bringing line 15), then the right مَ.
  - All 30 guide plays are found in the recorded audio.
  - This shows real touch input through the app, but it is not a finger on a device.

## Other files
- **`clean_run_log.txt`, `real_clicks_run_log.txt`:** the app logs, with every guide line and letter sound in order and each recording's "finished after N ms".
- **`lipsync_explain_line_every_0.2s.png`:** Thaloub's face every 0.2 s during line 3 on the simulator. The jaw follows the recording's loudness, and he gestures toward the board.
- **`clean_run_contact_sheet.png`:** one frame every 6 s of the clean video.

## Earlier "relaunch" mystery: explained
The device log showed real touch events (`UIEvent type 0` delivered to the app window) at the moments the game closed and re-opened. Someone was clicking in the Simulator window during those recordings: a click on the home button closed the game, and a click on the step-7 card opened it again. It was correct behaviour under real input, not a bug.
