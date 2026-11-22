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
- **Thaloob on Home:** static placeholder from `FTH-01-THALOOB-PREVIEW.png` (front crop). Body-front SVG is a part sheet, not an assembled character — **no `flutter_svg`** added.
- **SceneBackground:** forest palette from Desktop `Thaloob Paint Bubbles.html` (file lives outside the repo root; not imported).
- **Gallery:** debug-only via long-press on `StarChip`.
- **Android builds / APK / disk cleanup:** not run this milestone (client: iOS simulator only).
