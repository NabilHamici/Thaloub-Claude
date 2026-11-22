# Osratouna · Al-Fatha — Project Context for Cursor

> Read this file fully before writing any code. It is the single source of truth for the app.
> Also read `OSRATOUNA_CONTEXT_ADDENDUM_v2.md` (kept in the repo root). **Where this file and the addendum disagree, the addendum wins.** This file has been merged to incorporate addendum v2.
> Source documents: client spec "Osratouna Fatha Production Bible v2" (PDF, 35 pages) and the client's 9-step path image for the adventure رَسَمَ.
> Precedence: **addendum v2 > this file > PDF**. Disagreements with the PDF are listed in section 15; disagreements that the addendum overrode are listed in section 15.1.

---

## 1. What we are building

A **children's Arabic reading game** (pre-readers; target age ~4–6 is an assumption to confirm) in the style of **Lingokids**: landscape, game-first, very polished, playful.
The child plays with **Thaloob (ثعلوب), a fox mascot**, and learns Arabic letters with **fatha** (فَتْحة) and how letters join (الوصل) to read a first word.

- Product feel: *the child plays with Thaloob*, it is **not** a worksheet or a quiz app.
- Lingokids is a **benchmark for principles and premium feel only** (polish, depth, friendliness, rhythm, character-led motion). **Never copy its UI, assets, logo, characters or levels.**
- The first adventure is the word **رَسَمَ** ("he drew"), letters **رَ سَ مَ**. After it works end to end, the same system is reused for ~25 words (FTH-01 … FTH-25).
- **Platforms:** **iOS and Android are both first-class.** One Flutter codebase; every feature, asset and test must work on both. Do not defer either platform.

### Core principle (from the PDF)
The child sees a game and an adventure. The team sees a skill, measurement, data, and real reading evidence. We never show "a lesson": we build a game that leads to decoding Arabic.

### Definition of success
A new child can open the app, understand what to do **without help**, learn through play, and finish the رَسَمَ adventure feeling they only played with Thaloob. It must work **offline**, resume after a force-close, and log attempts locally — on **both** iOS and Android.

---

## 2. Product rules (non-negotiable)

1. **Game-first.** The child understands "what do I do?" from motion and sound within a few seconds. No long text, no paragraph instructions.
2. **Rhythm.** Every 20–60 s something changes (new colour, path opens, an item appears). No dead repetition.
3. **No game over. No punishment.** A wrong answer gives a gentle, non-rewarding reaction (never an X, never a buzzer, never lives lost). Learning stays audible and clear.
4. **No "Correct!" modals, no score screens.** Feedback is physical and instant: pop, paint, Thaloob reacts. Celebrations are short (2–4 s) and skippable by play.
5. **Hint rule:** after **2 wrong attempts** or **4–6 s of no action**, show a hint (glow the right target + Thaloob points). **No hint in cold-read probes.**
6. **Child-facing text is minimal.** Allowed examples: «هَيّا نُكْمِل», «هَيّا نَلْعَبْ», «دَوْرُكَ الآن», «حاوِلْ مَرَّةً أُخْرى». **Forbidden:** "Correct!", "Try again", "Score 4/5", "Lesson complete" and any technical microcopy.
7. **Thaloob never covers the letter, the target or the learning moment.**
8. **One audio speech channel.** A new prompt stops the old one (no overlap). Music is ducked under speech. Configure the **iOS audio session** (plays with silent switch on; mix/duck correctly) and **Android audio focus**; both keep this rule.
9. **Immersive session.** Hide bottom navigation during play; keep one simple exit button.
10. **Offline-first.** The whole رَسَمَ adventure works in Airplane Mode after install. No network permission needed for gameplay on either platform; everything is bundled.
11. **Touch targets:** glass / secondary controls ≥ **56 dp**; main / primary buttons ≥ **72 dp**. Works on phone and tablet landscape (iOS and Android).
12. **No ASR** (speech recognition) in the MVP. An adult records the child's independent reading through a hidden **Observer Mode**.
13. **Reward is simple:** one star, once, plus a short celebration. Replaying never grants it again. No gems, streaks or economy.
14. **Meaning of the word is revealed only after assessment** (the payoff), never before the cold read.
15. **Safe areas.** Respect notch, Dynamic Island, Android cutouts and gesture bars on both platforms.
16. **Lifecycle.** On background/foreground, pause audio and timers on both platforms and resume from the last checkpoint.
17. **Design system.** Every screen uses the shared theme/tokens/components (section 20). No hard-coded colours, sizes or fonts in feature screens after M0.2.
18. **Dual-platform verification.** Every milestone is verified on one iOS device/simulator **and** one Android device/emulator before it is called done (`PLAT-01`).

---

## 3. Scope

### MVP — must build
- Flutter app shell for **iOS and Android** + **Home** screen with Thaloob and one CTA «هَيّا نُكْمِل».
- Premium design system (section 20) + Design Gallery (M0.2).
- **Fatha path / trail:** 9-step path for رَسَمَ (path card or winding trail of 9 stops); other adventures can appear locked later. MVP home focuses on Thaloob + the single big CTA and the رَسَمَ path.
- The complete **رَسَمَ adventure** as a **9-step path** (section 5), working offline, with real production assets.
- The 4 reusable game engines (section 6): **Pop & Catch, Thaloob Run, Al-Wasl Magic, Sound Trail**.
- Hidden **Observer Mode** + cold read + meaning payoff + one-star reward (section 9).
- Single **Audio Manager**, versioned **ContentPack JSON** + **AssetManifest**, **local store**, **attempt log**, **checkpoint/resume**.
- A **second fixture** (a different word/letters) proving content-is-data (section 10).

### Designed but NOT built now
Search & Discover and Drag & Build engines · cloud accounts / multi-child sync / parent dashboard · subscriptions / App Store billing · CMS / remote config / A-B testing · ASR / automatic voice scoring · the full 25 adventures · long songs, rewards world, multi-currency economy.

### Not our job
Writing the curriculum, words or pedagogy (the pedagogy team provides them) · inventing a new Thaloob design or IP · building a complex backend or microservices · copying Lingokids assets/UI/levels.

---

## 4. Tech stack (decided)

| Layer | Choice |
|---|---|
| App / UI / navigation / RTL / data loading / dialogs / observer / path | **Flutter (Dart)** — **iOS + Android** first-class |
| Game loop, collisions, particles, camera, tap/drag in game scenes | **Flame** |
| Thaloob character + short scene animations | **Open:** Rive rig **or** code-driven puppet — decide before the Thaloob milestone (spike SVG→Rive first). Fallback remains a renderer behind the same controller. |
| Not used | **Unity** (client decided it does not fit) |

Recommended (confirm in PRs and document in `docs/decisions.md`):
- State management: **Riverpod**.
- Local storage: **SQLite** (drift or sqflite) with migrations, for Attempt / Checkpoint / ReadingEvidence / Mastery. Explain trade-offs in the decision note.
- Audio: one `AudioManager` wrapping a single speech channel + SFX + music with ducking; preload before the interaction appears; a failed audio load must retry, not freeze the session; platform-specific iOS session + Android focus.
- Locale: Arabic, **RTL**; Unicode source text; **Cairo** for UI and display (section 11.1); harakat verified on **both** platforms.
- Orientation: **landscape only** on iPhone, iPad, Android phone and tablet (`AndroidManifest` + iOS `Info.plist`).
- Device matrix (final models before delivery): low-cost Android phone, mid-range Android phone, Android tablet, small iPhone, large iPhone, iPad. Performance in **profile/release** only.
- Use **Flame inside the Flutter shell** (`GameWidget` per step). Do not build the whole app as a Flame game.

### CI plan (platforms)
- **Every push / PR:** `flutter analyze` + `flutter test`.
- **Android build job** and **iOS no-codesign build job** are part of the plan (add/wire when M1 is done; keep analyze+test green until then).
- Golden Arabic / layout checks must cover both platforms (`AR-01`, `PLAT-01`, `UI-01`).

---

## 5. The رَسَمَ adventure — 9-step path (FTH-01)

**Word:** رَسَمَ ("he drew"). **New letters:** رَ · سَ · مَ.
**Joining rule:** ر does **not** connect to the letter after it. س connects to م.
**Fantasy:** Thaloob wants to finish a magic painting. His colours, brushes and the bridge letters are missing.
**Child-visible goal:** finish Thaloob's painting.
**Hidden team goal:** discriminate the three sounds, link them to symbols, understand joining, blend ر-س-م, then attempt independent reading.

**Fixed letter colours in every step:** ر **purple** `#7B3FE4` · س **teal-green** `#13A777` · م **orange** `#F5871F`.

**Only one character: Thaloob.** (The client's image also shows a rabbit and squirrel; the decision is to use **Thaloob only**. Skins change the background, props and goal, never the character.)

| # | Step | Type | Engine | Skin / goal |
|---|---|---|---|---|
| 1 | Hear ر | video/animation | `clip` | Thaloob paints ر and says it clearly 2–3×, then «دَوْرُكَ الآن» |
| 2 | Play ر | game | `thaloob_run` | Thaloob runs; child taps to jump and collect 3 ر to complete the path |
| 3 | Hear س | video/animation | `clip` | Same template, letter س |
| 4 | Play س | game | `pop_catch` | Balloons carrying س; pop 3 to finish |
| 5 | Hear م | video/animation | `clip` | Same template, letter م |
| 6 | Play م | game | `pop_catch` (catch variant) | Falling م cards; move a basket to catch 3 before they drop. **Variant of Pop & Catch is an assumption to confirm with the client.** |
| 7 | Discrimination | game | `pop_catch` | Hear a sound, pick the right letter among ر / س / م |
| 8 | Joining | game | `wasl_magic` | Drag letters right→left; س joins م, ر stays separate; word shape morphs |
| 9 | Sound & reading | game | `sound_trail` | Finger crosses the word right→left; each unit lights and sounds; blend; then independent pass |

After step 9: **Observer cold read → meaning payoff (Thaloob draws) → one star + micro celebration → progress map / "once more".**

### The path must be data, with independent steps
The client requires that each step is independent in config so a step can be **removed, reordered or have its game swapped without reprogramming the path**. Build a **PathRunner** that reads a list of steps; never hardcode the order in Dart.

```json
{
  "adventureId": "FTH-01",
  "word": "رَسَمَ",
  "newLetters": ["رَ", "سَ", "مَ"],
  "mission": { "theme": "magic_painting", "goalKey": "finish_thaloob_painting" },
  "steps": [
    { "id": "S1", "enabled": true, "type": "clip",  "engine": "clip",        "configRef": "FTH-01-S1-CLIP-RA.json" },
    { "id": "S2", "enabled": true, "type": "game",  "engine": "thaloob_run", "configRef": "FTH-01-S2-RUN-RA.json" },
    { "id": "S3", "enabled": true, "type": "clip",  "engine": "clip",        "configRef": "FTH-01-S3-CLIP-SA.json" },
    { "id": "S4", "enabled": true, "type": "game",  "engine": "pop_catch",   "configRef": "FTH-01-S4-POP-SA.json" },
    { "id": "S5", "enabled": true, "type": "clip",  "engine": "clip",        "configRef": "FTH-01-S5-CLIP-MA.json" },
    { "id": "S6", "enabled": true, "type": "game",  "engine": "pop_catch",   "configRef": "FTH-01-S6-CATCH-MA.json" },
    { "id": "S7", "enabled": true, "type": "game",  "engine": "pop_catch",   "configRef": "FTH-01-S7-DISCRIM.json" },
    { "id": "S8", "enabled": true, "type": "game",  "engine": "wasl_magic",  "configRef": "FTH-01-S8-WASL.json" },
    { "id": "S9", "enabled": true, "type": "game",  "engine": "sound_trail", "configRef": "FTH-01-S9-BLEND.json" }
  ],
  "assessment": { "observerMode": true, "coldProbeId": null },
  "rewardPolicyId": "reward_v1",
  "contentVersion": "fatha_2.1.0"
}
```

Naming policy: stable ASCII IDs for files and keys; Arabic text lives **inside** data/content only (e.g. `FTH-01-S4-POP-SA.json`, `FTH-01-LTR-RA.wav`, `FTH-01-THALOOB.riv`).

---

## 6. Game engines (reusable; each has a fixed contract)

Engines never know the word رَسَمَ. They receive a **Config**, emit **Events**, save/restore **State**. Content, letters, sounds and skin come from data.

### ENG-G01 · Pop & Catch (steps 4, 6, 7)
- **Goal:** turn repeated listening/recognition into a fast, fun physical action.
- **Loop:** `prompt → spawn → tap/catch → physical_feedback → quota_progress → micro_celebration`.
- **Child:** hears a sound (e.g. سَ), then pops/catches the correct moving object. Each success changes the world (paint colour, a path opens…).
- **Config:** `targets, distractorPolicy, rounds, quota, spawnPattern, speed, skin, successEffect, wrongReaction, hintAfter`, `hintAfterWrong`, `recordFirstAttempt`.
- **Rules:** no "right/wrong" screen. The correct target pops/collects; a distractor gives a harmless non-rewarding reaction. After 2 errors in training show a hint (not in a cold probe). Distractors come **only from letters already introduced** (`introduced_only`).
- **Tech:** Flame animation is enough; pool objects; stop tapping while feedback plays to avoid double-attempts.
- **Analytics:** `game_start, prompt_played, first_attempt, target_hit, distractor_hit, hint_shown, round_complete, game_complete`.
- **Acceptance:** 30–60 s per round; first attempt saved before any hint; no overlapping audio; same spawn order not repeated.
- **Skins needed:** `paint_bubbles` (prototype), `balloons` (S4), `falling_basket` (S6, move a basket left/right), `discrimination` (S7, 3 choices).

### ENG-G02 · Thaloob Run (step 2)
- **Goal:** hide retrieval inside a simple movement/platform game; the child feels they are playing with Thaloob.
- **Loop:** `countdown_short → auto_run → encounter → jump/collect → world_consequence → checkpoint → finish`.
- **Child:** Thaloob runs automatically in a horizontal scene. Tap to jump over obstacles and collect the target letters (ر). Correct letters give a coloured/safe path; a wrong one gives a short bounce/slow-down.
- **Config:** `targetAudio, targetSet, levelLength, speedCurve, spawnTimeline, jumpPhysics, obstacleSet, collectiblePrefab, wrongConsequence, starPath`.
- **Rules:** **no lives, no death, no game over.** Learning stays audible; movement must not become harder than reading. Smooth movement, stable collisions, no impossible jumps, no penalty.
- **Tech:** Flutter shell + Flame; Thaloob via chosen renderer (Rive or code puppet). Pure Flutter is acceptable if performance and handoff are proven.
- **Analytics:** `run_start, target_spawn, jump, collect_correct, collect_wrong, obstacle_hit, checkpoint, run_finish`.
- **Acceptance:** collisions deterministic, resume from checkpoint, 1 s–0.5 s bounce/slow-down for errors, star trail on success.

### ENG-G05 · Al-Wasl Magic (step 8) — the signature engine
- **Goal:** the child **sees** the Arabic letter change shape and join as the word is built.
- **Loop:** `tiles → drag_RTL → snap → recompute_shaping → morph → synchronized_audio → completed_word`.
- **Child:** drags letter units from right to left in the correct logical order. When they snap, the contextual shapes next to them change (morph 250–450 ms). The letter/unit stays visually traceable.
- **Config:** `graphemes, joiningRules, logicalOrder, displayColors, targetWordUnicode, audioPerUnit, morphDuration, hintMode`.
- **Rules:** source text is **Unicode logical text**. **No presentation forms, no PNG words, no teaching-diagrams.** ا د ذ ر ز و do **not** join to the following letter (ر stays separate; س and م join). Rebuild the whole word shaping after each snap (e.g. glyph layers or bounding boxes), animate between states.
- **Golden tests (mandatory):** رَسَمَ → ر separate; س+م joined. دَفَعَ → د separate. وَقَفَ → و separate. أَكَلَ → hamza on alif is **qat'** (أ), and no RTL reversal. Run on **iOS and Android**.
- **Analytics:** `wasl_start, tile_pick, tile_drop, snap_correct, snap_wrong, reshape, word_complete, hint_shown`.

### ENG-G06 · Sound Trail / Blend (step 9)
- **Goal:** turn blending into a touch gesture, then move to reading the whole word.
- **Loop:** `word_ready → guided_start → finger_crosses_units → phoneme_sync → blend_reveal → child_attempt`.
- **Child:** drags a finger right→left over the word. Each unit lights up and plays its sound **once**; then the word blends. **Guided pass** with the full model; **Independent pass** with the same word and **no model audio**; the UI says «دَوْرُكَ الآن».
- **Config:** `wordUnicode, segmentation, hitZones, audioUnits, blendAudio, guidePath, independentMode, highlightStyle`.
- **Rules:** success of the trail is **not** evidence of reading. Independent reading is recorded through Observer Mode, separately. Hit zones are tied to the **real glyph positions after layout** — never assume fixed letter distances.
- **Analytics:** `blend_start, unit_enter, unit_audio, blend_complete, independent_prompt, observer_open`.
- **Acceptance:** correct RTL; each sound plays once per sweep; no overlap; works with joined shapes; no meaning image before the cold read.

### Clip step (steps 1, 3, 5) — short letter intro
Template: Thaloob enters (2–3 s) → the letter with its fatha appears → clear pronunciation **2–3×** with natural gaps → «دَوْرُكَ الآن» + 2–3 s silence → **straight into the game**. Target 15–22 s, **skippable only on replays**. Built as a Rive/Flame scene driven by a `clip` config (letter, audio refs, timing markers), not a baked video. The clip must never reveal the meaning of the word.

---

## 7. Thaloob — the mascot (single character)

**Hard rules**
- Use the client's **provided SVG artwork** (full-body frames, hands, etc.). **Do not redesign Thaloob, replace him, or change his look.**
- He is the only character. Never add the rabbit or the squirrel.
- He is the main interaction partner in every step: the child must feel they are *playing with Thaloob*.

**Step 0 for the assets (do this before any rigging):** inventory every SVG the client supplied (file name, viewBox, group/layer names, which are body, head, ears, eyes, mouth, arms/hands, tail, props) and write `docs/thaloob_asset_inventory.md`. Flag anything missing (e.g. a pose, a hand shape). *(Done for File 2.)*

**Rendering approach — still open (decide before the Thaloob milestone)**
1. **Option A — Rive:** import the SVG parts into the **Rive Editor**, rig one **state machine**, export `FTH-01-THALOOB.riv`. Spike first: confirm layers and gradients survive import. *Cursor cannot author `.riv` binaries; the animator builds it in Rive. Code only against the contract below.*
2. **Option B — code-driven puppet:** animate the layered SVG/parts in Flutter/Flame as a puppet.
3. **Interim fallback:** static SVG / sprite poses behind the **same controller interface**, so engines never change when the renderer changes.

**Controller contract (renderer-agnostic)**
```dart
abstract class ThaloobController {
  void play(ThaloobState s, {double? lookAngle});        // idle, enter, wave, talk, run, jump, stumble, cheer, hmm, point, paint, giggle
  Future<void> reactToTarget(Offset target, {double radius}); // see 7.1
  void lookAt(Offset p);                                  // eyes/head follow the finger
  void setProp(ThaloobProp p);                            // brush, basket, none
  Stream<ThaloobEvent> get events;                        // contact, landed, finished
}
```
**MVP animation states:** idle · enter · run · jump · stumble/bounce · celebrate · draw/paint, plus talk, wave, hmm (head tilt), point (hint), giggle (tap on Thaloob).

### 7.1 Reaction to a tapped target (required in Pop & Catch and any tap-the-letter game)
When the child taps a letter/bubble, **Thaloob reacts physically to that specific target**, then the game result plays:

1. **Locate** the target's live position relative to Thaloob (never fixed coordinates; targets float).
2. **Turn first:** body leans and head/eyes turn toward the target. If it is on his left he faces left; on his right he faces right. He must face it **before** moving.
3. **Move toward it** (short hop-run) to a spot from which his front paw can reach.
4. **Decide the motion from the height difference** (shoulder height vs target centre):
   - Target **significantly higher** → **jump**; extend one front paw at the **peak** and touch it (high-five).
   - Target at **about the same height or slightly above** → **no forced jump**: turn, extend the paw and tap it naturally.
5. **Contact moment:** emit `contact`; the game applies the outcome (pop, paint drop, wobble) at this moment.
6. **Land smoothly, return to the original position, resume idle.**
7. **Never overlap:** while a reaction runs, further taps are ignored (input lock). Cancel cleanly on screen change/pause.
8. Keep Thaloob's look intact; use his own arm/hand parts, stretch the arm toward the target angle, add squash-and-stretch for playfulness.

A working **HTML design preview** (`thaloob.html`) exists as a visual/timing reference for Pop & Catch (layout, colours, bubbles, paint reveal, speech bubble, HUD) and ambient forest motion. It is a **reference only**, not code to port.

---

## 8. Architecture

### 8.1 Folder structure (from the PDF, extended)
```
lib/
  app/
    theme/           # M0.2 design tokens + ThemeData
  core/{audio,analytics,storage,localization,assets,system}/
  domain/{curriculum,activity,attempt,reading_evidence,mastery,checkpoint}/
  data/{content_pack,local_store,repositories}/
  engines/
    engine_registry.dart
    clip/            pop_catch/   thaloob_run/   wasl_magic/   sound_trail/
    search_discover/   # deferred
    drag_build/        # deferred
  features/{home,fatha_path,adventure_session,observer,config}/
  character/thaloob/   # controller, rive and/or puppet + fallback renderers
  ui/                  # reusable design-system widgets (M0.2)
assets/packs/fatha_1_0_0/{audio,art,video,rive,levels,config}/
test/{unit,widget,golden,integration,performance}/
docs/{architecture.md,engine_contract.md,decisions.md,thaloob_asset_inventory.md,design_system.md,font_qa.md}
```

### 8.2 Engine interface
```dart
abstract class LearningGameEngine<C extends EngineConfig> {
  String get engineId;
  Future<void> preload(C config);
  Widget build(GameContext context, C config);
  Stream<GameEvent> get events;
  Future<EngineCheckpoint> snapshot();
  Future<void> restore(EngineCheckpoint checkpoint);
  Future<void> dispose();
}
```
What matters is the contract: every engine **takes a Config, emits Events, saves/restores State, and knows nothing about the word رَسَمَ**.

### 8.3 Engine registry
```dart
final engineRegistry = {
  'clip':        ClipEngine(),
  'pop_catch':   PopCatchEngine(),
  'thaloob_run': ThaloobRunEngine(),
  'wasl_magic':  WaslMagicEngine(),
  'sound_trail': SoundTrailEngine(),
};
```
Adding a new adventure must **not** require touching engine code.

### 8.4 Path runner (new)
`PathRunner` loads the adventure JSON, resolves each step's engine from the registry, runs steps in order, saves a **Checkpoint after every step**, applies the `enabled` flag, and supports reorder/remove/replace-engine purely via JSON. Navigation, dialogs, RTL, data loading and observer UI stay in Flutter.

### 8.5 Minimal entities
| Entity | Key fields |
|---|---|
| ContentPack | packId, version, schemaVersion, hash, assetManifest |
| Activity / Step | id, engineId, config, skills, prerequisites, contentVersion |
| Attempt | attemptId, childId, activityId, promptId, firstChoice, correct, hintCount, durationMs, timestamp |
| ReadingEvidence | itemId, childId, unseenVerified, observerScore, assistance, durationMs, timestamp |
| Checkpoint | adventureId, activityId, engineState, stateVersion, rewardGranted |
| Mastery | skillId, estimatedLevel, evidenceCount, lastReviewed, nextReviewAt |
| AssetManifest | assetId, type, locale, path, checksum, duration, approvalStatus |

Every Attempt carries a stable `clientEventId`/`attemptId` to avoid duplicates on future sync. **Mastery is never tied directly to winning a game**: a `SelectionPolicy` decides later what is shown; Mastery represents what we believe the child knows.

### 8.6 Offline-first
ContentPack and all رَسَمَ assets are local (bundled or a downloadable pack) and verified by checksum. The session itself never depends on the network. No gameplay network permission on iOS or Android.

---

## 9. Observer Mode, assessment and reward

- **Observer Mode** is hidden from the child (adult gate). It records independent reading **without ASR**. Parent entry is **not** a visible home button.
- **Observer score v2:** `0` Incorrect/No read · `1` Assisted/Partial (read after help or self-correction after a cue; does not raise mastery with the same weight) · `2` Independent (read the target word without audio model or hint). Also record assistance, approximate duration and an optional note.
- **Cold read:** no word audio and no meaning image before it. Never show hints. The probe uses only words made of already-taught letters/vowels. (Transfer probes use curated real-word banks, never invented words.)
- **What does NOT count as reading:** tapping the right letter; collecting letters in the runner; building the word by drag after seeing the model; following the guided Sound Trail; repeating the word after hearing it.
- **After the test only:** meaning payoff — Thaloob actually draws and the child hears/sees «رَسَمَ» once (2–4 s) — then **one star** + micro celebration (2–4 s). `replay` never grants the reward again.
- Events: `session_start, adventure_open, engine_start, prompt_played, first_attempt, attempt_correct, attempt_wrong, hint_shown, checkpoint_save, observer_open, observer_score, reward_granted, session_end`.

---

## 10. Content is data (acceptance test)

At delivery the client will ask the developer to swap **Fixture FTH-01-A1** for a different one (e.g. different letters/colours/placeholder) **only through JSON/manifest**. If any change needs editing Dart inside `PopCatchEngine` or `WaslMagicEngine`, the test **fails**.
Therefore: no letters, colours, sounds, words or counts hardcoded inside engines. A second fixture (e.g. FTH-02 مَسَكَ, letters م س ك) must run through the same engines.

Example activity config (Pop & Catch, step 4):
```json
{
  "id": "FTH-01-S4",
  "engine": "pop_catch",
  "skills": ["sound.sin_fatha"],
  "rounds": 3,
  "targets": ["سَ"],
  "distractorPolicy": "introduced_only",
  "skin": "balloons",
  "hintAfterWrong": 2,
  "recordFirstAttempt": true
}
```

---

## 11. Arabic and RTL rules

- Teaching text is **Unicode, logical order**. Never rely on presentation forms; never use PNGs for words; never insert zero-width characters (U+200B/C/D).
- Distinguish the **pedagogical drag unit (tile)** from the **final visual word**. Drag order is the **logical order** of items, never visual left/right order.
- Letters taught in isolation (رَ سَ مَ) are drawn as **separate tiles**, never as one continuous string, so shaping can never join them.
- Harakat must render correctly with **Cairo** on **every target device (iOS and Android)**; test font sizes and line height so marks are never clipped.
- Non-joining letters: ا د ذ ر ز و never connect to the following letter. This is **engine behaviour**, not a content hack.
- أ in أَكَلَ is **hamza qat'** (a short /a/), not a madd alif. Never teach madd here.
- Do not use letter-shape variation as a "mystery letter" in a sound task. Pairs like ب/ت/ث, ف/ق, س/ش enter **only after both are introduced**, never before.
- Letters and words must never be mirrored by RTL layout mistakes (QA: `RTL-01`).
- Stable ASCII IDs/paths; Arabic lives in data and UI text, not in file names.
- Arabic shaping and diacritic placement can differ between iOS and Android — verify every golden word on both (`AR-01`, `PLAT-01`).

### 11.1 Font decision (addendum v2)

- **Cairo** (bundled, offline, OFL) is the font for **UI and for big letters and words**. Use weights **800/900** for display; **600** for small labels.
- **Reem Kufi is not used** for letters or words (M0 showed collapsed word spacing and a joined-looking final م).
- Cairo must pass harakat checks on both platforms in M0.1 (`docs/font_qa.md`). If a Cairo case fails, report with screenshot and cause — **do not silently switch fonts**.
- Other candidate fonts may remain in the repo until the final decision is recorded in `docs/decisions.md`; then remove unused ones.

## 12. Audio, video and animation policy

- Real human, clear Arabic voice. **TTS is not acceptable in the final build** (a placeholder TTS may exist during development only).
- One teaching speech channel: a new prompt stops the old one; **no overlap**. Music ducks under speech; SFX are short and quieter than speech.
- Platform setup: iOS audio session (silent switch / mix-duck) and Android audio focus — both preserve the one-speech-channel rule.
- **Preload** audio before the interaction appears. A failure retries; it never freezes the session.
- Separate files for: phoneme, word, instruction, hint, success, neutral retry, SFX, music.
- Animation timing lives in **timing markers/data**, not hardcoded delays inside animation code.
- Required MVP audio: letters ر · س · مَ, the word رَسَمَ, intro, turn, hint, success, neutral retry, SFX, music bed.
- Required MVP art: Thaloob states, backgrounds (studio intro, runner path, bridge/word clean scene, final drawing), balloons/collectibles/star trail/paint bubbles, letter labels and feedback variants.
- Every tap: soft sound + visual response. No harsh buzzers.

## 13. Persistence and resilience

- Every attempt: `firstAttemptCorrect`, `hintCount`, `durationMs`, `timestamp`, saved **locally** before anything else.
- Quit/force-close at any moment, then reopen → return to the **correct checkpoint** (QA `SAVE-01`).
- Background/foreground on **both** platforms: pause audio and timers; resume from checkpoint.
- A double tap or rapid tap on the same prompt **must not create a double Attempt** (QA `TAP-01`).
- `reward` is never granted twice after reopen/replay (QA `REWARD-01`).
- Manifest checksum: a missing asset fails loudly and visibly in logs (QA `CONTENT-01`).

## 14. Acceptance (QA IDs from the spec)

`OFF-01` full adventure in Airplane Mode after install · `AR-01` golden Arabic words render and shape correctly on **iOS and Android** · `WASL-01` رَسَمَ morph correct (ر separate, س+م joined), no glyph jump · `RTL-01` logical drag order never reversed by the engine · `AUDIO-01` fast replays never produce two teaching sounds at once · `TAP-01` rapid tap does not duplicate an Attempt · `RUN-01` consistent spawn/collision, errors never cause game over · `SAVE-01` force-close resumes at the right checkpoint · `PROBE-01` no word audio and no meaning image before cold read · `EVENT-01` firstAttemptCorrect + hintCount + durationMs saved · `REWARD-01` reward not repeated · `CONTENT-01` missing asset caught by checksum · `DATA-01` second fixture runs by config only · `PERF-01` no visible stutter on the runner/wasl screens on the agreed device matrix (measured in profile/release) · `UI-01` touch targets and layout work on phone and tablet landscape · `OBS-01` the child cannot open Observer Mode by ordinary tapping · **`PLAT-01`** same features and behaviour on iOS and Android.

**FTH-01 acceptance checklist**
A new child starts without a long explanation · the screen never looks like a worksheet/QCM · the objective is visible inside the story · the scene changes at least 3 times in the minimum path · Arabic shaping golden tests pass on both platforms · Airplane mode + force-close resume + audio overlap tests pass · Attempt log distinguishes training from the independent probe · a second fixture works from JSON only · design-system screens only (no ad-hoc colours/fonts after M0.2).

## 15. Where this file differs from the PDF (decisions after the PDF)

| Topic | PDF | Decision recorded here |
|---|---|---|
| Visible path of رَسَمَ | 4 activities (A1–A4) | **9 independent steps** (client decision), built on the same 4 engines + a `clip` step |
| Letter intro | one clip for all 3 letters | **one clip per letter** (steps 1, 3, 5) using one template |
| Per-letter games | not specified | steps 2, 4, 6 each focus one letter (3 items each) |
| Step IDs / file names | `A1…A4` | `S1…S9` |
| Characters | Thaloob only | **Thaloob only** (rabbit/squirrel in the client image are not used) |
| Lives/hearts | no lives, no game over | The client image shows hearts in the discrimination step. **Never implement lose-lives or game over.** If hearts are shown, they are decorative progress. Confirm with the client. |
| Basket game | not specified | treated as a **Pop & Catch variant** (to confirm) |

### 15.1 Where addendum v2 overrides earlier context decisions

| Topic | Earlier context | Addendum v2 (wins) |
|---|---|---|
| Platforms | Android first; iOS later | **iOS and Android both first-class** |
| Font | Display Reem Kufi + UI Cairo (M0 trial) | **Cairo only** for UI and big letters/words (800/900 display) |
| Touch targets | ≥ 48 dp | Secondary ≥ **56 dp**; primary ≥ **72 dp** |
| Thaloob renderer | Rive preferred with Flame fallback | **Open** (Rive vs code puppet); decide before Thaloob milestone after SVG→Rive spike |
| UI | Minimal shell first | **Premium design system** (section 20) required; every later screen uses it |
| Roadmap | M0 → M1… | Insert **M0.1** (font QA) and **M0.2** (design system); do not renumber M1–M12 |
| Home | One CTA | Thaloob in scene + big CTA + 9-step trail/card; no visible parent button; floating bottom nav only if multi-section |

If something is unclear, **ask**; do not guess and do not invent curriculum.

## 16. Working agreements for Cursor

1. **One milestone per prompt.** Do not build ahead. Each milestone ends with: what was done, files changed, how to run, tests, known gaps.
2. **Engines are generic.** No hardcoded letters, words, colours, counts or sounds in engine code. Read everything from config.
3. **Do not invent content.** Words, letters, audio scripts and pedagogy come from the team. Use clearly marked placeholders.
4. **Never add**: game over, lives loss, "Correct!" modals, score screens, long child text, ASR, accounts, payments, cloud, new characters.
5. Write **unit tests** for logic (hint rules, attempt logging, path runner, shaping rules), **golden tests** for Arabic words on **both platforms**, and a **widget/integration test** per engine.
6. Keep small, readable commits. Update `docs/architecture.md`, `docs/engine_contract.md`, `docs/decisions.md`, `docs/design_system.md` as you go.
7. Prefer clean, boring Dart over clever abstractions. Flutter handles UI/navigation/data; Flame only inside `GameWidget`s; character rendering only through the Thaloob controller.
8. Performance matters: pool game objects, avoid per-frame allocations, measure in **profile/release**.
9. Placeholders must be obvious (named `placeholder_*`) so they can be replaced with real assets without code changes.
10. If a requirement here conflicts with the PDF, follow section 15. If it conflicts with addendum v2, **follow the addendum**. If still unclear, stop and ask.
11. After M0.2: no hard-coded colours, sizes or fonts in screens — use the design system.
12. Verify each milestone on **one iOS + one Android** target before calling it done.

## 17. Build roadmap (each item = one prompt)

| # | Milestone | Done when |
|---|---|---|
| M0 | Project bootstrap: Flutter + Flame + Rive deps, landscape lock (iOS+Android), RTL, lint, CI analyze/test, `docs/decisions.md` | App runs, landscape, Arabic RTL, empty shell on both platforms |
| **M0.1** | **Arabic font QA with Cairo on iOS and Android** | **`docs/font_qa.md` passes; screenshots in `docs/font_qa/`** |
| **M0.2** | **Design system and shell (section 20)** | **Theme, tokens, components + Design Gallery run on both platforms; `docs/design_system.md`** |
| M1 | Core services: AudioManager (iOS session + Android focus), local store + migrations, analytics logger, ContentPack loader + AssetManifest checksum; **wire Android + iOS no-codesign CI build jobs** | Unit tests pass; CI builds planned/green |
| M2 | Shell screens: Home (Thaloob + CTA + path trail), immersive session — all via design system | Navigates; no bottom nav in session; dual-platform check |
| M3 | Thaloob: controller interface, chosen renderer (after spike decision), state demo screen | All MVP states playable |
| M4 | PathRunner + EngineRegistry + step JSON + checkpoint per step | A fake engine runs a 9-step path from JSON |
| M5 | `clip` engine (letter intro template) for steps 1, 3, 5 | 3 letters play from config |
| M6 | Pop & Catch engine + paint-bubbles skin + Thaloob target reaction (7.1) | Step-7-style round works end to end |
| M7 | Pop & Catch skins: balloons (S4), falling basket (S6), discrimination (S7) | 3 skins via config only |
| M8 | Thaloob Run (S2) | Jump/collect/checkpoint, no game over |
| M9 | Al-Wasl Magic (S8) + Arabic golden tests | `WASL-01`, `RTL-01`, `AR-01` pass on both platforms |
| M10 | Sound Trail (S9) | RTL sweep, units sound once, independent pass |
| M11 | Observer Mode, cold read, meaning payoff, reward | `PROBE-01`, `REWARD-01`, `OBS-01` pass |
| M12 | Resilience: force-close resume, Airplane Mode, second fixture, performance pass | `SAVE-01`, `OFF-01`, `DATA-01`, `PERF-01`, `PLAT-01` pass |

### CI jobs (plan)

| Job | When | Purpose |
|---|---|---|
| `analyze-test` | Every push/PR (already) | `flutter analyze --fatal-infos` + `flutter test` |
| `android-build` | Wire at end of **M1** | Debug/release assemble (no signing secrets required for CI debug) |
| `ios-build` | Wire at end of **M1** | `flutter build ios --no-codesign` on macOS runner |

Review with the client **after each engine**, not only at the end. After رَسَمَ is approved step by step, the same system is reused for the remaining words.

## 18. Open questions (assumptions until answered)

1. Basket game (S6) is a Pop & Catch variant — assumed yes; **confirm with client**.
2. Hearts in the discrimination step — assumed decorative only, no loss.
3. Clip steps (1, 3, 5) as Rive/Flame scenes, not baked video — assumed yes; **confirm with client**.
4. Final device matrix (Android phones/tablet + small/large iPhone + iPad) — to be chosen before delivery.
5. Which exact Thaloob poses/hand shapes exist in the client's SVG set — answered by the asset inventory in section 7.
6. Final voice recordings for ر · س · مَ and رَسَمَ — ear-check still open (`SOURCE_MAP` verified-by-ear = NO).
7. **Thaloob animation:** Rive rig vs code puppet — decide before M3 after SVG→Rive spike.
8. Rename `FTH-01-SUCCESS` / `FTH-01-SUCCESS-SHORT` if lengths are swapped after ear-check.
9. Missing assets: music bed, short SFX, dedicated hint line, brush/basket props.

## 19. Definition of done (MVP)

A new child can install on **iOS or Android**, open the app and finish رَسَمَ completely in **Airplane Mode**. A session closed by force resumes at the right checkpoint. Every first attempt, hint and duration is saved locally. No double tap or audio overlap creates a duplicate attempt. The final رَسَمَ appears in correct Arabic shaping: isolated tiles first, then the connected form. A second fixture runs through the same engines with **JSON only**. UI uses the premium design system. The team receives installable builds for both platforms, the source repo, run/build docs, the asset list and a QA report including `PLAT-01`.

---

## 20. Premium UI / UX and design system (addendum v2)

Reference: Lingokids-style **feel** (rich purple environment, big rounded picture cards, chunky orange CTA). Match polish, depth and friendliness — **never** copy Lingokids art, logo or characters.

### Look
- Deep saturated background gradient (indigo → purple) with soft glows and gentle moving shapes. In-game scenes: bright forest world from the HTML preview.
- Big rounded cards (~28–36 dp radius), thick soft shadow, inner highlight; picture-first; short Cairo label on a white tab at the bottom of the card.
- One chunky primary button: orange gradient, thick darker bottom edge, white heavy text, pressable (moves down 4–6 dp). Pill shape.
- Small round glass buttons for secondary actions (exit, sound, replay).
- Badges («جديد») as small rounded pills; stars as a pill chip with a gold star.
- Floating bottom navigation pill **only** if there is more than one section. MVP home: Thaloob + single big «هَيّا نُكْمِل».

### Home (MVP)
- Thaloob large, waving, idle motion, look-at-touch.
- Path card or winding **9-stop trail** (3 clip + 6 game): current glowing, finished filled with letter colour, locked dimmed but never scary.
- Star chip top corner (RTL: top-start / visual top-right). Parent/Observer entry hidden.

### Motion
- Eased entrances (~400–700 ms springs). Button squash/release. Light card float.
- Low-intensity ambient motion (trees, clouds, butterflies, windmill from HTML preview) — never distracting during a task.
- Honour **reduce motion**: playable and calm with ambient off.

### Colour tokens (starting values — tune in M0.2)
| Token | Value |
|---|---|
| Letter ر | `#7B3FE4` |
| Letter س | `#13A777` |
| Letter م | `#F5871F` |
| CTA gradient | `#FFB52E` → `#FF7A18`, edge `#C4560B` |
| Ink | `#2A1B54` |
| Paper | `#FFF8EC` |
| Glass | `rgba(255,255,255,.82)` |
| Environment | `#2B1B6B` → `#5B2FB8` |

### Typography
- Cairo 800–900 headings / letters / buttons; Cairo 600 small labels.
- Explicit line height so fatha/harakat are never clipped.

### Layout
- Design for **16:9 landscape**, scale to tablet; safe-area-aware menus; fixed design-resolution scale for game scenes.

### M0.2 build scope (only)
- `lib/app/theme/`: colours, Cairo text styles, spacing, radii, shadows, durations, curves.
- Widgets: `PrimaryButton`, `GlassIconButton`, `StarChip`, `BadgePill`, `ContentCard`, `SceneBackground`, `PathTrail` (9 stops, data-driven, **no game logic**).
- Temporary Design Gallery (RTL, landscape, pressed states).
- Widget tests; golden/screenshot on one iOS and one Android size.
- `docs/design_system.md`.
- Safe-area handling + reduce-motion switch.
- **Do not** build engines, Thaloob rendering, or audio in M0.2.
