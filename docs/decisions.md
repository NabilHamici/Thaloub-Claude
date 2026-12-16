# Decisions

Living log of project decisions. Context file wins where it conflicts with the PDF (`OSRATOUNA PROJECT CONTEXT.md` §15).

---

## 2026-11-22 — Thaloob rendering & client SVG set

- **Preferred renderer:** Rive state machine (`FTH-01-THALOOB.riv`), per context §7. Flame sprite/static poses remain the interim fallback behind the same `ThaloobController`.
- **Client SVGs** (from `~/Desktop/File 2`, now under `assets/packs/fatha_1_0_0/art/thaloob/`): layered **part sheets** (body, limbs, head, ears, eyes, mouth, tail, hands) at five angles, plus expression sheets and a hand-gesture sheet.
- **Not present in the SVG set:** animation frame strips; dedicated run / jump / stumble / cheer / paint art; brush or basket props.
- **Rig status:** nobody has rigged these parts into a `.riv` yet. Engines must not depend on a Rive file until it exists.
- **Do not redesign Thaloob** or invent replacement character art.

## 2026-11-22 — Audio pack format

- Production VO for FTH-01 was copied from `~/Desktop/Baby` as **`.m4a`** into `assets/packs/fatha_1_0_0/audio/`.
- **No conversion / normalization yet.** Loudness and format cleanup will be a separate script later.
- Every letter, word, and turn clip is **UNVERIFIED by ear** until explicitly approved (`SOURCE_MAP.md` column).
- Bike/Car props skipped for now (character-only art import).

## 2026-11-22 — M0 bootstrap (stack, fonts, Android)

### Toolchain
- **Flutter:** 3.50.1 (stable), **Dart:** 3.14.0.
- **Project:** `osratouna_fatha`, Android-only for now (`flutter create . --platforms=android`). iOS deferred.
- Existing `assets/packs/fatha_1_0_0/**` and prior `docs/**` were left byte-identical (append-only for this file).

### Pinned packages (exact)
| Package | Version | Why |
|---|---|---|
| `flame` | `1.38.2` | Game loop / engines later (§4) |
| `rive` | `0.14.11` | Thaloob state machine later (§7) |
| `flutter_riverpod` | `3.5.0` | App state; clear providers, testable, fits Flutter shell |
| `flutter_lints` | `6.0.0` | Lint baseline |
| `flutter_localizations` | SDK | Arabic Material/Cupertino/Widgets delegates **offline** — not a third-party network font loader |

**Why Riverpod:** recommended in context §4; compile-safe providers; no BuildContext lookup for DI; works cleanly beside Flame `GameWidget`s without making the whole app a Flame game. `material_ui` appears only as a **transitive** dependency of `flutter_riverpod` 3.x on this SDK — not added by us as a direct dependency.

### Fonts (bundled OFL, offline)
- **Display (rounded):** Reem Kufi — `assets/fonts/ReemKufi.ttf`, licence `assets/fonts/OFL-ReemKufi.txt` (SIL OFL 1.1).
- **UI (readable):** Cairo — `assets/fonts/Cairo.ttf`, licence `assets/fonts/OFL-Cairo.txt` (SIL OFL 1.1).
- Both evaluated from the old Baby project; licences confirmed OFL. No `google_fonts` runtime download.

### Android
- **minSdk = 24** (matches Flutter 3.50 default). Chosen as the floor for the low-cost phone target: still widely available, supports current Flutter embedding / Flame / Rive native without forcing API 26+. Can raise later if a plugin requires it.
- Landscape locked via `sensorLandscape` in the manifest + `OrientationLock` in Dart.
- Immersive system UI via `ImmersiveMode` service (`SystemUiMode.immersiveSticky`), restored with `edgeToEdge`.

### Extra direct dependency (Flutter 3.50)
- **`material_ui: 1.11.1`** — Flutter 3.50 deprecated `package:flutter/material.dart` in favour of `package:material_ui/material_ui.dart`. Added as a **direct** dependency so imports are non-deprecated and `flutter analyze --fatal-infos` is clean. Arabic/RTL delegates come from `GlobalMaterialLocalizations.delegates` in that package (offline).

## 2026-11-22 — iOS platform added for simulator check

- `ios/` generated with `flutter create . --platforms=ios` so M0 can run on the iPhone simulator.
- Landscape-only orientations set in `ios/Runner/Info.plist`.
- Existing pack assets / prior docs hashes unchanged.

## 2026-11-22 — M0.1 Cairo on iOS; Android verification deferred

Android verification (font QA on Android, PLAT-01) is DEFERRED by the client until the UI is approved on iOS. Code must stay platform-neutral. Cairo accepted on iOS with line heights 1.55 (body) and 1.8 (display).

## 2026-11-22 — M0.2 design system + Home (iOS inspect)

- **Entry:** `HomeScreen` replaces FontTestScreen as app home. Font QA remains reachable from the Design Gallery.
- **Thaloob on Home:** CustomPainter placeholder matching the premium Home HTML (bob / blink / wave). Body-front SVG remains a part sheet — **no `flutter_svg`** (avoids new package + disk).
- **Home layout SoT:** client premium HTML (purple night world, 1280×720 stage, side cards, RTL trail). Earlier forest `Thaloob Paint Bubbles.html` remains useful for in-game scenes.
- **Gallery:** debug-only via long-press on `StarChip`.
- **Android builds / APK / disk cleanup:** not run this milestone (client: iOS simulator only).

## 2026-11-22 — Thaloob animation spike (Task 1)

- Inspected all pack SVGs; body angles are Inkscape part layers; FACE sheets are emotion atlases in a different viewBox scale.
- Added **`flutter_svg: 2.2.3`** to render client SVG without redrawing (spike + future Home hero).
- Extracted FRONT layers to `assets/dev/thaloob_spike/front/` (dev only; pack files untouched).
- **Recommendation:** code puppet **now** for Home idle / simple reach; **Rive later** for game engines. Full report: `docs/thaloob_animation_spike.md`. Screenshot: `docs/thaloob_spike/ios_compare.png`.
- Task 2 (Home HTML rebuild) **not started** — waiting for approval of this spike.

## 2026-11-22 — Thaloob: code puppet now, Rive later (Task 1 accepted)

- **Home / shell:** code-driven SVG puppet behind `ThaloobController` (`CodeThaloobController` + `ThaloobView`).
- **Adventure engines (M3+):** Rive state machine when an animator delivers `FTH-01-THALOOB.riv` — engines keep the same controller interface.
- Animator handoff: `docs/rive_animator_brief.md`.

## 2026-11-22 — Task 2 premium Home (glass / aurora)

- SoT: `docs/reference/home_premium.html`.
- Design system widgets rebuilt for glass cards, aurora `SceneBackground`, gem letters, glass path trail, glossy CTA.
- Hero uses layered FRONT SVG puppet (idle / blink / tail / ear / look / wave / giggle / rigid reach). FACE mouth tiles **not** remapped — scale fallback.
- Screenshot: `docs/design_qa/ios_home_v2.png`.

## 2026-11-22 — Claude Thaloob hierarchical rig adopted

- SoT: Claude `thaloob_rig_core.js` + pivots/hierarchy/IK/poses from the HTML preview.
- Flutter port: `lib/character/thaloob/thaloob_rig.dart`; Home still uses `ThaloobController`.
- Side layers extracted to `assets/dev/thaloob_spike/side/` from `BODY-Q3-SIDE.svg` (pack untouched).
- Docs: `docs/reference/thaloob_rig_core.js`, `thaloob_rig_spec.md`; `docs/rive_animator_brief.md` updated.
- Rive remains the later path for engines; code puppet is no longer the spike-quality stub.

## 2026-11-23 — M2/M3 Nabil Home + Iris

- **Home SoT:** `docs/reference/Nabil.html` (replaces `home_premium.html` for the shell Home).
- **Design system:** `lib/design_system/` with Nabil tokens + reusable components; showcase via `--dart-define=DESIGN_SYSTEM=1`.
- **Thaloob:** existing Claude SVG puppet (`lib/character/thaloob/`); HTML fox stand-in discarded. `play(..., loop: true)` for Home waving.
- **Iris:** reusable `IrisPageRoute` + `IrisController` (`lib/app/navigation/iris_page_route.dart`); Mission is a placeholder word screen only.
- **Audio:** `AudioManager` UI-sfx hooks + `assets/audio/ui/placeholder_*.wav`. **No new audio package** — playback is hook/log only until we justify `audioplayers` / `flame_audio` (synth in Dart is forbidden).

## 2026-11-26 — M1 native Flame Ra clip + run

- **WebView HTML runtime retired for path steps 1–2.** `assets/games/thaloob_run.html` kept as visual/gameplay reference only.
- **Flame engines:** `lib/engines/clip/ra_clip_game.dart`, `lib/engines/thaloob_run/thaloob_run_game.dart`.
- **Thaloub:** same Claude SVG kinematic rig via `ThaloobFlameComponent` (+ `leap` pose, world `u` / `jy`).
- **Audio:** added `audioplayers` behind `AudioManager` for offline pack `.m4a` + UI wav. All pack clips remain **UNVERIFIED by ear**. No speechSynthesis / WebAudio.
- **flutter_svg:** already present; used for card art + paint pool (letters/words remain Flutter `Text` / Cairo).

## 2026-11-24 — Adventure Path (رَسَمَ map)

- **SoT:** `docs/reference/adventure_path.html` (Claude preview). Inventory: `docs/path_ui_inventory.md`.
- **Screen:** `lib/features/fatha_path/adventure_path_screen.dart` replaces Mission placeholder as Home iris destination.
- **Thaloob:** same `CodeThaloobController` / `ThaloobView` (no stand-in fox). Hop is Flutter translation arc; cheer uses existing pose.
- **Iris:** Home still uses `IrisPageRoute`; in-path step completion uses same-screen `IrisOverlay` (same 1.5s / curve / colour). Dev PREVIEW note omitted.
- **No new packages.** Games/clips inside steps not built — iris returns and marks the step done.
- **Cold read** between step 9 and celebration deferred to its own screen later.

## 2026-12-14 — Adventure entry (Lingokids-style launch) + card polish

- **Reference:** Lingokids recording `Screen Recording 2026-12-14 at 12.47.45 PM.mov` (entry at ~00:03); card grid still `Screenshot 2026-12-14 at 12.49.00 PM.png`.
- **Entry:** `AdventureLaunchRoute` + `AdventureLaunchController` replace `IrisPageRoute` for Home → path and path card → activity. 1.6 s forward (lift → sheet rises from bottom + tile flight with overshoot → title → hold → dissolve), 0.9 s reverse. Reduce motion: 280 ms cross-fade. `IrisPageRoute` kept (unused by these screens); `IrisOverlay` still used for completed games.
- **Hold shorter than the reference (~0.5 s vs ~2 s):** Lingokids holds while loading; our activities are built at once, and the letter intros start their audio on mount.
- **Home:** launch shows no word and no title (VOCAB-01); the open card itself flies. Journey pips (9) on the open card; deck depth on all cards.
- **Art:** no new raster illustrations (no image-generation tool in this environment); the nine existing in-style PNGs are reused, shown uncropped-ish (1.5:1 window) in palette-coloured tiles.


## 2026-12-14 — MVP completion pass (PDF re-read)

- **Definitive status:** `docs/mvp_completion_checklist.md`, traced to the PDF (35 pages).
- **Audio ownership:** all project audio is owned by the owner (incl. `FootSteps.mp3`, music, balloon pop, `thaloub_sfx`). The generator marks audio `owned`; only H-1/H-2/H-3/H-6 recordings stay `pending_review`. Not a licensing blocker.
- **CONTENT-01:** `assets/audio/thaloub_sfx/` and `assets/ui/path_cards/home/` were bundled but missing from the asset manifest; added to `tool/gen_content_packs.py` and the coverage test; manifest regenerated (278 assets).
- **UI cues (U-1, owner to approve):** `UiSfx` pointed at silent placeholder files (−91 dB). They now play existing project sounds at 55 % volume. Revert = restore the four paths in `AudioManager.assetPaths`.
- **Full suite under load:** 50 failures in a contended run were all per-test timeouts (another `flutter run` app pinned a CPU core); the suite is run with `-j 2 --timeout 4x` on this machine.

## 2026-12-14 — Steps 7/8 silent سَ + step 8 pen pull

- **Silent سَ, code cause (steps 7 and 8):** `VoiceLineDirector.say` dropped a line equal to the one *currently playing*. Step 8 announces a joined pair 1 s after the link, often while the tapped سَ is still sounding → the pair's سَ was dropped («مَ… أَحْسَنْت» only). Step 7 after a wrong tap during the round's سَ: «… نَحْنُ نُريدُ» then silence. Fix: `say(v, again: true)` for those letters (`join_game.dart` pair; `paint_game.dart` wrong-tap target, round prompt target, correct-tap repeat). Tests: `join_letter_sound_test`, `paint_teaching_intro_test` (both fail without the fix).
- **Silent letters, device cause (real iPhone only):** audioplayers' iOS item-ready wait can be dropped ("setUpPlayerItemStatusObservation leaked its continuation"), so `play()` never returns and the line waited out its ~5 s safety timer in silence. Fix: `AudioManager.playIntroVoice` replays a line on a fresh player if it has not started within 900 ms (logged, `voiceRetryCount`); UI cues use a 3-player pool (`uiGo` + `uiPop` no longer cancel each other). Test: `voice_start_retry_test` (fails without the guard). `--dart-define=AUDIO_DEBUG=1` turns on the plugin log for device diagnosis.
- **Step 7 intro "missing" on the owner's phone:** the step resumed from a saved round checkpoint (`restored:2/3`, SAVE-01 behaviour) left by an earlier unfinished replay. A fresh start plays the full teaching intro + demo (simulator log; `paint_teaching_intro_test`).
- **Step 8 pen pull:** after the walk a settling step left Thaloub facing away (`dir +1`), and the pull skipped its turn, so the paw reached back to his hip. `_joinPull` now always faces the pen, grips the handle with the front paw (aim follows the handle), plants feet, leans back on three heaves while the pen loosens (`qalamLoose`, draw-only), pops free, steadies and raises it high. Cue contract unchanged. Test: `join_pull_test`; evidence `docs/design_qa/join_pull_2026-12-14/`.
- **Step 7 intro on resume (owner test, iPhone):** every step 7 launch on the owner's child profile logged `restored:3` — a saved round-3 checkpoint, never cleared because each visit ended mid-step. `_restore` was written "the opening story is not replayed", so the board-haul, explanation, bubble sounds and Thaloub's own سَ demonstration were skipped on every resume. Change (`paint_game.dart`): a saved *round* now replays the full teaching introduction first (board, explain, meet, demo with Thaloub's tap, «الآنَ دَوْرُك»), then continues at the saved round with the same bubbles, wrong taps and totals; painted regions and stars show from the first frame; nothing overwrites the saved checkpoint during the intro. A finale-only checkpoint still goes straight to the finale. Tests: `paint_checkpoint_test` (k = 0…6), `step_resume_test` step 7, `paint_teaching_intro_test`.
