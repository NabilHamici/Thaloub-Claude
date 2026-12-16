# Step 7: «لَوْحَةُ ثَعْلوب السِّحْرِيَّة». Arabic guide-recording script

These are Thaloub's 22 guide recordings, taken from the implemented game (`lib/engines/paint/paint_game.dart`, `lib/engines/paint/paint_voice.dart`).

**Pronunciation.** We teach the fatha sounds رَ / سَ / مَ, never the letter names الراء / السين / الميم.
- **The game supplies the letter sounds.** Wherever a sound must be heard, the game plays the existing recordings straight after the guide line:
  - `assets/GamePlay1/LetterRA.m4a`
  - `assets/GamePlay2/LetterSA.m4a`
  - `assets/GamePlay4/MaIntro04_Ma_1.m4a`
- **Guide lines never say the sound.** End the lines that lead into a sound on an inviting, rising «…».

**Integrated 2026-12-12.** All 22 recordings are in the game.
- **Line 9's filename:** it was delivered as `Paint09_Find_2..m4a` (double dot). It is used under exactly that name and was not renamed.
- **Lengths:** each line's length in `lib/engines/paint/paint_voice.dart` is the file's measured duration.
- **Lip-sync:** `lib/engines/paint/paint_voice_mouth.dart` holds the per-recording mouth data. If a recording is replaced, regenerate it and update that line's length.

**Delivery.**
- **Files:** `.m4a`, mono, about 0.2 s of silence before and after, peaks around −3 dBFS, loudness around −16 to −18 LUFS.
- **Folder:** put the files in `assets/GamePlay5/`.
- **Duration:** "Max" is the longest the moment allows. Shorter is fine, because the game waits for each file's real end.

| # | File | Arabic | When it plays | Delivery | Max | Pause after |
|---|---|---|---|---|---|---|
| 1 | Paint01_Pull.m4a | هَيّا… هَيّا! ثَقيلَةٌ جِدًّا! | While hauling the board on its rope, at the moment it gets stuck and he heaves | Straining, out of breath, funny | 2.4 s | No |
| 2 | Paint02_Phew.m4a | أوووف… كانَتْ ثَقيلَة! | He has dragged it into place and flopped down, panting (before he wipes his brow) | Exhausted, comic sigh | 2.4 s | No |
| 3 | Paint03_Explain.m4a | اُنْظُرْ! هٰذِهِ لَوْحَتي السِّحْرِيَّة… نَرْسُمُ عَلَيْها بِالأَصْوات! | Back on his feet, turning to the child | Proud, full of wonder | 4.2 s | No |
| 4 | Paint04_Meet.m4a | تَعالَ نَسْمَعُ الفُقاعات… | Three bubbles (رَ، سَ، مَ) rise out of the paint pot | Inviting, curious | 2.2 s | No. Each bubble then plays its sound in turn (رَ… سَ… مَ) |
| 5 | Paint05_Demo.m4a | سَأُريكَ كَيْفَ نَلْعَب… أَيْنَ الحَرْفُ الَّذي يَقولُ… | He starts the demonstration (cups his ear) | Playful teacher, rising at the end | 3.6 s | No. The سَ recording follows at once; then he thinks, says "aha!" and walks to the سَ bubble |
| 6 | Paint06_Found.m4a | وَجَدْتُها! | He has tapped the سَ bubble himself; its paint comet flies to the board | Triumphant | 1.4 s | No (the board bursts with magic) |
| 7 | Paint07_YourTurn.m4a | الآنَ دَوْرُك! اِسْمَعْ جَيِّدًا… وَالْمَسِ الفُقاعَةَ الصَّحيحَة. | Back at his place, brush in paw, before round 1 | Warm, encouraging | 3.8 s | No (round 1 starts) |
| 8 | Paint08_Find_1.m4a | أَيْنَ الحَرْفُ الَّذي يَقولُ… | Rounds 1 and 4, once the bubbles have settled | Inviting, rising; stop on the «…» | 2.2 s | No. The letter sound follows; then the child's turn |
| 9 | Paint09_Find_2.m4a | اِلْمَسِ الفُقاعَةَ الَّتي تَقولُ… | Rounds 2 and 5 | Inviting, rising | 2.2 s | Same as #8 |
| 10 | Paint10_Find_3.m4a | أُريدُ الحَرْفَ… | Rounds 3 and 6 | Inviting, rising | 1.6 s | Same as #8 |
| 11 | Paint11_Good_1.m4a | أَحْسَنْت! | Correct, rounds 1 and 4 (the bubble flies to his brush and its sound is heard again) | Happy, proud | 1.2 s | No (he paints, then does a backflip) |
| 12 | Paint12_Good_2.m4a | رائِع! | Correct, rounds 2 and 5 | Excited | 1.2 s | No |
| 13 | Paint13_Good_3.m4a | مُمْتاز! | Correct, rounds 3 and 6 | Proud, celebratory | 1.2 s | No |
| 14 | Paint14_NotThis.m4a | هٰذا صَوْتٌ آخَر… نَحْنُ نُريدُ… | First wrong tap in a round: the bubble wobbles and plays its own sound, then this line, then the asked sound | Kind, playful, never disappointed | 2.4 s | No. The target sound follows |
| 15 | Paint15_OnlyOne.m4a | هٰذِهِ هِيَ! اِسْمَعْ… | Second wrong tap: the other bubbles fade and the right one glows | Encouraging | 1.8 s | No. The target sound follows |
| 16 | Paint16_Hint.m4a | اُنْظُرْ هُنا… اِسْمَعْ… | After 7 s without a touch, Thaloub points at the right bubble (repeats every 7 s) | Gentle helper | 1.8 s | No. The target sound follows |
| 17 | Paint17_Stage2.m4a | الآنَ… ثَلاثُ فُقاعات! | After round 2 (stage 2: three bubbles) | Playful challenge | 2.0 s | No |
| 18 | Paint18_Stage3.m4a | الآنَ كُلُّ الفُقاعاتِ بِلَوْنٍ واحِد… اِسْمَعْ جَيِّدًا! | After round 4 (stage 3: one colour for all) | Mysterious, then focused | 3.4 s | No |
| 19 | Paint19_Done.m4a | اِكْتَمَلَتِ اللَّوْحَة! | The sixth part is painted | Triumphant | 1.8 s | No |
| 20 | Paint20_Alive.m4a | اُنْظُرْ… اللَّوْحَةُ تَتَحَرَّك! | The painting comes alive (sun, kite, birds, flowers) | Amazed | 2.0 s | No |
| 21 | Paint21_Champion.m4a | أَنْتَ بَطَلُ الأَصْوات! اِسْمَعِ الحُروفَ تُغَنّي… | The letters رَ سَ مَ rise out of the painting | Proud, then inviting | 3.2 s | No. رَ، سَ، مَ then play as each letter jumps |
| 22 | Paint22_Goodbye.m4a | إِلى اللِّقاءِ في الخُطْوَةِ التّالِيَة! | Fanfare and confetti; he waves; the screen fades back to the path | Warm goodbye | 2.8 s | No |

## Repeats and the child's turn
- **Once only:** lines 1–7 and 17–22 play once per game.
- **Can repeat:** lines 8–16 can play again.
- **Prompts:** each one ends with the real letter sound. The child then has as long as they like. Nothing else is said until they touch something or 7 s pass (a hint, line 16).
- **Listen again:** the button replays only the letter sound.
