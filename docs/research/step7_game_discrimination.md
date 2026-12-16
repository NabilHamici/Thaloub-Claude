# Step 7: لُعْبَةُ التَّمْيِيز. Reference research and design proposal

*Research only. No game code, assets, path or progression was changed. Waiting for approval before implementation.*
*Date: 2026-12-11.*

---

## 1. Our nine-step path

**Source:** `assets/Screenshot 2026-12-11 at 12.10.17 PM.png`, titled «رحلة «رَسَمَ» من السماع إلى القراءة — المسار الكامل — 9 خطوات».

| # | Step | What the child does | Status |
|---|---|---|---|
| 1 | إسمع رَ | Short video presenting the sound رَ | done |
| 2 | لعبة رَ | Jump with Thaloub and catch 3 رَ | done (Thaloub Run) |
| 3 | إسمع سَ | Short video presenting سَ | done |
| 4 | لعبة سَ | Tap the balloons carrying سَ, collect 3 | done (balloons) |
| 5 | إسمع مَ | Short video presenting مَ | done |
| 6 | لعبة مَ | Move the basket to catch 3 مَ before they fall | done (Letter Factory) |
| **7** | **لعبة التمييز** | **«استمع إلى الصوت واختر الحرف الصحيح من بين: رَ ، سَ ، مَ»** | **this task** |
| 8 | الوصل | Discover how the letters join: سَ joins مَ, رَ stays separate | later |
| 9 | مسار الصوت والقراءة | Slide a finger right to left over رَسَمَ and hear رَ… سَ… مَ, then read the word | later |

The path's step-7 card shows:
- **Thaloub**, saying «الْتَقِطْ سَ!».
- **Three glowing letter bubbles:** رَ in purple, مَ in orange and سَ in green, with سَ glowing and a hand tapping it.
- **Three hearts** at the top left.
- **A three-star board** at the top right.
- **Fixed letter colours** for every step: رَ purple, سَ green-turquoise, مَ orange.

**Where step 7 sits:** steps 1–6 teach each sound on its own, one listening step and one practice step per letter. Step 7 is the first time the three sounds compete: the child must hear a sound and pick its letter among the others. Step 8 then joins the letters, and step 9 reads the word رَسَمَ. So step 7 is the review checkpoint for the sound-to-letter link, and it is what lets steps 8 and 9 work.

---

## 2. The Google Drive folder

Folder: <https://drive.google.com/drive/folders/1LEz1EIGcVu02b4fShsIAIETcFLubs8xE>

**Access:**
- **How:** no browser tools were available in this session. The folder is public ("anyone with the link"), so I read it directly: the folder page, the embedded folder view for the full listing, Drive thumbnails, and the actual video files through Drive's public download links. Nothing was signed in.
- **Count:** the folder holds **83 videos** (`AS_001.mp4` … `AS_083.mp4`), not 74. The index is in `step7_reference/drive_folder_index.txt`.
- **Names:** generic, so they say nothing about content.

**How I narrowed it down:**
1. I fetched the thumbnails (82 of 83; `AS_083` had none) and tiled them into `step7_reference/folder_thumbnails_*`.
   - Each thumbnail is the video's first frame: the Lingokids phonics map just before an activity opens, so the activity's name is readable.
   - The folder is a walkthrough of the Lingokids phonics path, one activity per video.
2. **The Lingokids unit structure mirrors our path one-for-one:**
   ```
   Watch: Letter Sound 'A' → Collect: Letter Sound 'A' →
   Watch: Letter Sound 'S' → Catch: Words Starting with 'S' →
   Watch: Letter Sound 'T' → Discover: Words Starting with 'T' →
   Review: Letter Sounds 'A','S','T' → Identify / Match … → next unit
   ```
   Three "watch, then practise" pairs, then **"Review: Letter Sounds"** over the unit's three letters. Our step-6 reference (the factory catching game) was one of the "Collect" activities.
3. **I downloaded and studied four candidates in full**, with 1–2 s frame sheets and the voice-over transcribed by whisper.cpp:

| Video | Activity | Verdict |
|---|---|---|
| `AS_010.mp4` | **Review: Letter Sounds 'P','M','C'** (cave, bubbles) | **Selected.** Sound → letter among the unit's letters |
| `AS_032.mp4` | **Review: Letter Sounds 'G','F','L'** (race theme) | **Confirms the pattern.** The same skill with three choices per round |
| `AS_020.mp4` | Differentiate: Initial Sounds (space) | Not step 7. Picture → its first letter, which is about words, closer to step 8/9 |
| `AS_018.mp4` | Identify: Items and Sounds (night sky) | Not step 7. "Tap the object that starts with 'n'", about objects, not letters |

Other "Review: Letter Sounds" videos exist for later units (`AS_043`, `AS_046`, `AS_059`, `AS_067`, by their thumbnails). I didn't watch them, because two different skins of the same activity already agreed.

---

## 3. The selected reference

- **File:** `AS_010.mp4`, "Review: Letter Sounds 'P', 'M', 'C'" (96 s).
- **Drive link:** <https://drive.google.com/file/d/1l19ZmN46L1umed9jInP2EHheeQQKTLeE/view>
- **Supporting reference:** `AS_032.mp4`, "Review: Letter Sounds 'G', 'F', 'L'" (111 s): <https://drive.google.com/file/d/1-6_yqX-bl2Mqxp8NaQev7g0YM0kjGZaz/view>

**Why it matches لعبة التمييز:**
- **Same place in the sequence:** the review right after three letters were taught, as step 7 follows our steps 1–6.
- **Same skill:** the child hears a sound and must find its letter among other letters. Exactly «استمع إلى الصوت واختر الحرف الصحيح».
- **The prompt names the sound, never the letter:** "the letter that **says** /m/". That is our «مَ, never الميم» rule.
- **The decoys are real letters,** including letters learned earlier: in round 3 the decoy is **m**, the previous answer.
- **The screen matches our path card:** floating letter bubbles, a character who asks for the letter, and a three-slot progress board.

**Why not AS_020 or AS_018:** they train finding the first sound of a word or object, which uses vocabulary. Step 7 is only letters and sounds, and our words come in steps 8–9.

---

## 4. AS_010 breakdown, with timestamps

Frames were sampled at 1 fps (`step7_reference/AS_010_frames_*.jpg`). Voice timings are whisper segments, accurate to about ±2 s; the full text is in `AS_010_transcript.txt`.

| Time | On screen | Voice |
|---|---|---|
| 0:00–0:03 | The map; the "Review: Letter Sounds 'P','M','C'" card is tapped. A title card follows | |
| 0:04–0:09 | A purple cave shaft. Lisa, an orange cat, stands at the bottom and looks up | "Can you help us?" |
| 0:05 | | "Lisa wants the letter that says /p/." |
| 0:09–0:11 | The camera pans up the shaft to the top ledges | |
| 0:10 | **Round 1:** bubbles **p** and **b** sit on ledges | |
| 0:11 | A green "Tap the letter" text pill appears | |
| 0:12–0:18 | The child drags the **p** bubble down the shaft. It spins gently, and the camera follows it down | "Perfect." |
| 0:19 | The bubble reaches Lisa and **bursts into a big framed "p"** with sparkles. Lisa smiles | |
| 0:21–0:22 | A progress pill at the top shows **p 🔒 🔒**: the first slot is filled | |
| 0:24–0:26 | Pan up again. **Round 2:** bubbles **m** and **a** | "Lisa is asking for the letter that says /m/." |
| 0:29 | | "Drag the bubble down the tower." (a nudge) |
| 0:30–0:36 | The child brings the **wrong "a"** bubble down | |
| 0:37 | It **bursts into a plain white puff**, with no letter. No penalty, no lost life | "That's not what she asked for." |
| 0:40–0:43 | Pan up. **Only the m bubble remains**: the decoy is removed for the retry | "Lisa is asking for the letter that says /m/." (repeated) |
| 0:48–0:56 | **m** goes down and bursts into a big green **m** | "Drag the bubble down the tower." / "Very good." |
| 0:57–0:59 | The progress pill shows **p m 🔒** | |
| 1:05–1:07 | **Round 3:** bubbles **m** (last answer, now a decoy) and **c** | "Lisa would like to have the letter that says /k/." |
| 1:17 | After hesitation, a **pointing hand appears on the c bubble** | "Drag the bubble down the tower." |
| 1:21 | **c** reaches Lisa and bursts into pink | "Very good." |
| 1:22–1:26 | The progress pill shows **p m c**, complete | "Thank you for helping to collect everything." |
| 1:27–1:29 | **Full-screen confetti.** Lisa celebrates | "You rock." |
| 1:30–1:37 | Back on the map; the card gets a green tick | "Awesome. You finished this activity. Keep it up." |

### AS_032 (the same activity, race theme)
- **Intro:** the child picks a runner, "Welcome to the big race! Answer the questions correctly to win!", then a countdown "3, 2, 1, go!".
- **Each round:**
  - three letter tiles appear under the track, and the voice says "Tap the letter that says /…/";
  - a correct tile turns **green** and the child's runner surges ahead ("Well done!", "Incredible!", "You're in first place!");
  - a wrong tile turns **red** and the correct one is then **shown in green** ("This is not the right answer! The correct answer was…"). The race simply continues.
- **End:** the finish, a podium, a trophy and confetti; "What a race!… Well done! You've completed this activity!"

---

## 5. Mechanics extracted

**A. Objective**
- **The skill:** a phoneme-to-grapheme link under competition. Hear a short letter sound and find its letter among other letters.
- **What it measures:** whether the child can tell apart letters they've learned separately. The decoys include previously correct letters, so the child can't just pick "the new one".

**B. Mechanics**
- **Rounds:** one per letter of the unit, three in total. Each round has 2 options in AS_010 and 3 in AS_032.
- **Action:** drag the bubble to the character in AS_010, or tap a tile in AS_032.
- **Correct:** the letter is "delivered", with a big letter reveal and a slot filling on the progress board.
- **Wrong:** soft, with no lives lost. AS_010 explains briefly and **removes the decoy** for the retry. AS_032 **shows the right answer** and moves on.
- **Hint:** after a few seconds of inaction, a pointing hand plus a voice line.

**C. Learning design**
- The character has a need: "Lisa wants…" or "help us". The child is helping, not being tested.
- Every prompt is a full sentence, and the sound comes last, where it's most prominent.
- Difficulty barely rises within the activity. It comes from decoys that are earlier answers.
- The child always ends with the right letter delivered; there is no failure state.
- Short: 3 rounds, about 1.5 minutes.

**D. Visual design**
- One focused scene with a single camera move (AS_010 pans up and down the shaft).
- Bubbles that bob and spin.
- A big letter "pop" as the reward.
- A small progress pill at the top.
- A confetti finale, then straight back to the map.

**E. Audio design**
- One clear narrator. The prompt starts as each round begins.
- Short praise on success ("Perfect", "Very good"). The wrong-answer line is neutral, never negative.
- A hint line on hesitation.
- A finale of three short lines.
- Music under everything, quieter under the voice.

---

## 6. Our original version: «لَوْحَةُ ثَعْلوب السِّحْرِيَّة» (Thaloub's Magic Painting)

### Concept
The whole journey is called «رَسَمَ» ("he drew"), and the path uses an easel in every listening step. So step 7 becomes a painting:
- **The scene:** Thaloub is painting a picture in the meadow, but his magic paints only answer to their sounds.
- **The bubbles:** a big paint pot bubbles up paint bubbles, each carrying a letter.
- **The rounds:** Thaloub calls a sound, and the child taps (or drags) the right bubble to his palette.
- **The reward:** Thaloub paints a new part of the picture with it.
- **The ending:** after the last round the finished painting comes to life, which sets up steps 8 and 9.

It keeps the reference's learning core:
- the sound is named, never the letter;
- the choices are among learned letters;
- the child helps Thaloub;
- wrong answers are soft;
- there are hints.

The theme, the world and the reward are our own. There's no cave, no cat, no race and no "deliver it to the character" metaphor.

### Sequence (recommended: 6 rounds in 3 short stages, about 2.5–3 min)

| Stage | Rounds | Bubbles | Purpose |
|---|---|---|---|
| 0. Welcome | | | Thaloub at his empty easel: «أَحْتاجُ مُساعَدَتَك!». He shows how by tapping the first bubble himself, a guided first touch. |
| 1. Two colours | 2 (e.g. سَ, رَ) | 2 bubbles, in the **fixed letter colours** | Warm-up. Colour helps; the sound decides. |
| 2. Three colours | 2 (e.g. مَ, سَ) | **3 bubbles: رَ سَ مَ**, in colour | The full choice of the path card. |
| 3. Paint only | 2 (e.g. رَ, مَ) | 3 bubbles, **all in the same neutral cream** | True discrimination by shape and sound, with no colour cue. |
| Finale | | | The painting completes and animates; celebration; back to the path (step 7 done). |

Each letter is asked twice. The order is shuffled, but never the same letter twice in a row, and the first answer is never the one just answered.

**One round:**
1. Bubbles rise out of the pot and **settle in place, bobbing slowly**. They never fall off-screen or time out.
2. Thaloub turns to the child, cups an ear and calls: «الْتَقِطْ… سَ!».
   - **A 🔊 "listen again" button** (Thaloub's ear) replays the sound as often as the child wants, which is essential for sound discrimination.
3. **The child taps a bubble.** Dragging it to the palette also works; tapping is primary, since the path card shows a tap and it's easier for 3-year-olds.
4. **Correct:**
   - the bubble flies to the palette and pops into a big glowing letter;
   - Thaloub says «سَ! أَحْسَنْتَ!» and paints a new part of the picture with a flourish;
   - one of the three stars on the easel's top board fills.
5. **Wrong:** a teaching moment, not a penalty.
   - The bubble wobbles, says **its own sound** in Thaloub's voice («هٰذا رَ»), and floats gently back to its place.
   - Thaloub tilts his head, kindly: «نُريدُ سَ… اِسْمَعْ: سَ!»
   - Hearing both sounds back to back is the core of discrimination.
   - After 2 wrong tries in a round, the decoys fade and only the target stays and glows (the reference's decoy removal), so the round always ends in success.
6. **Hint:** after 6 s with no tap, Thaloub points at the right bubble, it pulses, and the prompt repeats once. After a further 6 s, a hand icon appears.

**Stage transitions:**
- The palette refills.
- Thaloub announces the change: «الآنَ ثَلاثُ فُقاعات!» / «الآنَ كُلُّها بِلَوْنٍ واحِد… اِسْمَعْ جَيِّدًا!».

**Ending:**
- The last stroke completes the painting, and it comes alive: the sun rises, birds fly, and the three letters dance as رَ سَ مَ.
- Paint-splash confetti; Thaloub celebrates and says goodbye.
- It returns to the path with step 7 complete, so progress reaches 7. (Implementation follows the existing `AdventurePathScreen` pattern later.)

### How Thaloub guides
He acts the whole time:
- **Painting:** dabbing, stepping back to admire, scratching his head at a wrong bubble.
- **Listening:** cupping his ear when it's the child's turn to listen.
- **Gestures:** pointing for hints, leaning in toward the bubble his eyes follow, celebrating each stroke, and a big finale dance.

This reuses the existing `FoxActor` performances (`explain`, `earListen`, `balloonPoint`, `celebrate`, `goodbye`, the joy, surprised and silly faces), plus a few new ones: `paintDab`, `paintSweep`, `admire`, `scratchHead`.

### Environment and animation
- **Setting:** a sunny meadow studio (matching the path card) with a big easel, the paint pot puffing coloured steam, and a palette on a stool.
- **Background motion:** gentle wind in the grass and drifting clouds, using the time-based animation approach from the factory fix.
- **Bubbles:** iridescent, with the letter inside in Cairo and the fixed colours (cream in stage 3). They bob and catch the light.
- **The painting:** built from 6 hidden regions, each revealed with a brush-stroke wipe, then a living final scene.
- **Effects:** paint splats, sparkles and a star board. No lives or hearts (see question 1 below).
- **Platform:** native Flutter and Flame, landscape, offline, the same as steps 2, 4 and 6.

### Audio
- **Music:** a soft, light bed under everything, quieter under the voice.
- **Effects:** existing CC0 effects where they fit (pop, sparkle, whoosh, celebration, and the paint-pot bubbling from the factory set), plus new CC0 ones: brush strokes, paint splats, a soft "boop" for a wrong bubble, and a bubble wobble.
- **The child's pause:** quiet, as in steps 5 and 6.

### Voice recordings needed (Thaloub, MSA with diacritics; to be recorded, not generated)

| File | Arabic | When |
|---|---|---|
| Disc01_Welcome | أَهْلًا! أَنا أَرْسُمُ لَوْحَةً سِحْرِيَّة… وَأَحْتاجُ مُساعَدَتَك! | Opening |
| Disc02_HowTo | اِسْمَعْ جَيِّدًا… وَالْتَقِطِ الفُقاعَةَ الصَّحيحَة! | Before round 1, while he demonstrates |
| Disc03_PickRa | الْتَقِطْ… رَ! | Prompt |
| Disc04_PickSa | الْتَقِطْ… سَ! | Prompt |
| Disc05_PickMa | الْتَقِطْ… مَ! | Prompt |
| Disc06_GoodRa | رَ! أَحْسَنْت! | Correct رَ |
| Disc07_GoodSa | سَ! رائِع! | Correct سَ |
| Disc08_GoodMa | مَ! مُمْتاز! | Correct مَ |
| Disc09_ThisIsRa | هٰذا رَ. | Wrong bubble رَ says its own sound |
| Disc10_ThisIsSa | هٰذا سَ. | Wrong bubble سَ |
| Disc11_ThisIsMa | هٰذا مَ. | Wrong bubble مَ |
| Disc12_ListenAgain | اِسْمَعْ مَرَّةً أُخْرى… | Before the prompt is repeated after a wrong tap |
| Disc13_Hint | اُنْظُرْ… هٰذِهِ هِيَ! | Hint |
| Disc14_ThreeBubbles | الآنَ… ثَلاثُ فُقاعات! | Stage 2 starts |
| Disc15_NoColours | الآنَ كُلُّها بِلَوْنٍ واحِد… اِسْمَعْ جَيِّدًا! | Stage 3 starts |
| Disc16_Done | اكْتَمَلَتِ اللَّوْحَة! | Last stroke |
| Disc17_Champion | أَنْتَ تُمَيِّزُ رَ… وَسَ… وَمَ! | Finale |
| Disc18_Goodbye | هَيّا إِلى الخُطْوَةِ التّالِيَة! | Goodbye, back to the path |

The letter is always the sound (رَ / سَ / مَ), never its name. In the prompts the sound is the last thing said, after a short pause, so it stands out. Maximum lengths and the delivery notes will follow the format of the مَ script once you approve.

### Tests and verification (when implemented)
The same approach as step 6:
- story and rules tests: no failure state, decoy fade, hint timing, each letter asked twice, one voice at a time;
- real-gesture widget tests;
- simulator runs with captured audio;
- a real-finger check by you.

---

## 7. Questions for your approval

1. **Hearts on the path card.** The card shows three hearts, which suggests lives. Losing lives is punitive for ages 3–6, and neither reference takes anything away for a wrong answer. **I recommend no lives:** keep the star board for progress only. Should we drop the hearts, or keep them as decoration?
2. **Tap or drag.** The reference drags; the path card shows a tap. **I recommend tap as the main action, with drag also accepted.**
3. **Rounds.** The reference has 3 rounds. **I recommend 6** (3 stages: 2 colours, 3 colours, no colour), so each sound is heard and chosen twice and colour stops being a crutch. Or 3 rounds, to match the reference's length?
4. **The stage-3 neutral colour.** The fixed letter colours are a rule "in every step". Is it acceptable that stage 3 drops them on purpose for a few rounds, to test real discrimination?
5. **Prompt audio.** Should we record new prompts (Disc03–05), or reuse the pure letter sounds from earlier steps (`GamePlay1/LetterRA.m4a`, `GamePlay2/LetterSA.m4a`, `GamePlay4/MaIntro04_Ma_1.m4a`)? Reuse would sound like the earlier steps, but the voices and recording sessions differ.
6. **The painting's subject.** What should the finished painting show? A meadow scene that the final animation brings to life, or a picture that hints at step 9?
7. **The missing step-6 recording.** `MaFactory06_CatchCube_3.m4a` is still missing, and `MaFactory05` duplicates `MaFactory04`. This doesn't block step 7, but it's still open from step 6.

## 8. Limits of this research
- **Coverage:** I studied 4 of 83 videos in depth and triaged the rest by their opening frame, which shows the activity's name. The other "Review" videos weren't watched.
- **Transcripts:** automatic (whisper base.en), with segment times accurate to about ±2 s. A few words in AS_032 were lost under the music.
- **Frames:** sampled at 1–2.5 s, so very short animations between samples may be missed.
- **Copies:** the downloaded videos stayed in a temporary folder outside the project. Only small frame sheets, the transcripts and the folder index are saved, in `docs/research/step7_reference/`.
