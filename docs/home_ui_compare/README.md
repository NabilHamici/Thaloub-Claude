# Home UI compare — Nabil.html vs Flutter

**Date:** 2026-11-23  
**SoT:** `docs/reference/Nabil.html`  
**Platform checked this pass:** iOS Simulator (iPhone 17 Pro, landscape). Android emulator deferred (disk space / client request).

| File | Source |
|---|---|
| `html_nabil.png` | Chrome headless @ 1280×720 of `Nabil.html` |
| `ios_home.png` | `xcrun simctl` screenshot of Flutter Home on iPhone 17 Pro |

## Visual differences (could not match 1:1)

| Item | Reason |
|---|---|
| Thaloob art | HTML fox SVG discarded by design; uses Claude hierarchical SVG puppet (`lib/character/thaloob/`). |
| Avatar chrome | HTML fox-face avatar → simple face icon (must not reuse Thaloob as avatar). |
| Letter bubble “سَ” rendering | Cairo Text overlay vs SVG `<text>`; kerning/harakat seating can differ by ~1–2 px. |
| Card glow / glass blur | Flutter `BackdropFilter` + box shadows ≈ CSS `filter`/`backdrop-filter`; blur radii feel slightly softer on Impeller. |
| Star twinkle / ghost drift | Seeded `Random(42)` positions (deterministic); HTML uses fresh `Math.random()` each load. |
| Iris clip | Flutter draws expanding/shrinking filled circle overlay; HTML uses `clip-path` — edge antialiasing differs. |
| UI SFX | Placeholder WAV hooks only; no oscillator synth and no package playback yet. |
| Android screenshot | Deferred this pass. |

## FPS note

- **Device:** iPhone 17 Pro Simulator, debug Impeller/Metal.  
- **Home:** `RepaintBoundary` around `SceneBackgroundNabil`; stars/orbs/ghosts animate.  
- **Observed:** UI stayed smooth in interactive use on the simulator (no frame-time HUD captured in this pass). For a hard number, re-run with `flutter run --profile` + DevTools Performance on a physical device next milestone.

## Harakat check (iOS)

Logo، card tabs، CTA، speech bubble all use Cairo with elevated line heights (`NabilTypography`); no clipping observed on the iPhone 17 Pro landscape screenshot.
