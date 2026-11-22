# OSRATOUNA — CONTEXT ADDENDUM v2

Put this file in the repo root next to `OSRATOUNA PROJECT CONTEXT.md`. Where the two files disagree, **this addendum wins**. Read both completely before every milestone.

This addendum records decisions made after the context file was written: platforms, the font, the premium UI direction, and roadmap changes.

## A. Platforms: iOS and Android are both first-class

One Flutter codebase. Every feature, asset and test must work on both platforms. Do not defer either one.

Landscape only on both: `AndroidManifest.xml` and iOS `Info.plist` (iPhone and iPad). Respect safe areas (notch, Dynamic Island, Android cutouts, gesture bars).

Device matrix (final models chosen before delivery): low-cost Android phone, mid-range Android phone, Android tablet, small iPhone, large iPhone, iPad. Measure performance in **profile/release** only, never debug.

Arabic shaping and diacritic placement differ between iOS and Android. Verify every golden word on both (QA `AR-01`, `PLAT-01`).

Audio: configure the iOS audio session so game audio plays with the silent switch on and mixes or ducks correctly. Configure Android audio focus. Both must keep the "one speech channel + ducking" rule.

Offline: no network permission needed for gameplay on either platform. Everything is bundled.

Lifecycle: on background/foreground, pause audio and timers on both platforms and resume from the last checkpoint.

Build: CI analyzes and tests on every push. Add an Android build and an iOS no-codesign build job when M1 is done.

New QA IDs: `PLAT-01` (same build, same features and behaviour on iOS and Android), `UI-01` (touch targets and layout work on phone and tablet in landscape).

## B. Font decision

**Cairo** (bundled, offline, OFL) is the font for UI and for big letters and words. Use heavy weights (800/900) for display text.

**Reem Kufi** is not used for letters or words (M0 screenshot showed collapsed word spacing and a joined-looking final م).

Cairo must still pass the harakat checks on both platforms in M0.1 (`docs/font_qa.md`). If a Cairo case fails, report it with a screenshot and the cause. Do not silently switch fonts.

Letters taught in isolation (رَ سَ مَ) are drawn as **separate tiles**, never as a continuous string, so shaping can never join them.

Do not use presentation forms or zero-width characters. Logical Unicode only.

Other candidate fonts stay in the repo for now. Remove them only after the final font decision is recorded in `docs/decisions.md`.

## C. Differences from the context file

- **Platforms:** iOS and Android both required (the context file said Android first).
- **Font:** Cairo only for display and UI.
- A **premium design system** milestone is added (section F) and the UI direction in section E applies to every screen.
- The 9-step path stays as defined. The Thaloob animation approach is still open (Rive rig vs code puppet) and must be decided before the Thaloob milestone.

## D. Roadmap changes

Insert these after the existing M0 and renumber nothing else:

| ID | Milestone | Done when |
|---|---|---|
| M0.1 | Arabic font QA with Cairo on iOS and Android | `docs/font_qa.md` passes, screenshots saved |
| M0.2 | Design system and shell (section F) | Theme, tokens, components and a gallery screen run on both platforms |

Rules for every later milestone:

- Every screen uses the design system. No hard-coded colors, sizes or fonts in screens.
- Every milestone is verified on one iOS device or simulator and one Android device or emulator before it is called done.

## E. Premium UI / UX direction

Reference: the Lingokids home screen supplied by the client (rich purple environment, big rounded picture cards, chunky orange call-to-action, floating bottom tab pill). Match the **feel** (polish, depth, friendliness), not the content. Do not copy Lingokids art, logo or characters.

### Look

- Deep, saturated background gradient (indigo to purple) with soft glows and gentle moving shapes. In-game scenes use the bright forest world from the HTML preview.
- Big rounded cards (corner radius about 28–36 dp) with a thick soft shadow and an inner highlight. Content is picture-first, with a short Cairo label on a white tab at the bottom of the card.
- One chunky primary button: orange gradient, thick darker bottom edge, white heavy text, pressable (moves down 4–6 dp on press). Pill shape.
- Small round glass buttons for secondary actions (exit, sound, replay). Minimum touch target **56 dp**; main buttons **72 dp** or more.
- Badges ("جديد") as small rounded pills. Stars shown as a pill chip with a gold star.
- A floating bottom navigation pill only if there is more than one section. For the MVP, the home screen shows Thaloob and a single big «هَيّا نُكْمِل» button.

### Home screen (MVP)

- Thaloob large in the scene, waving, idle animations running, looking at the touch point.
- Big rounded path card or a simple 9-step trail (a winding path of 9 round stops: 3 clip steps and 6 game steps), current step glowing, finished steps filled with their letter color, locked steps dimmed but never scary.
- Star counter chip top corner (RTL: top right). Parent entry is hidden (see Observer Mode rules, not a visible button).

### Motion

- Everything eases. Entrances spring in (about 400–700 ms). Buttons squash and release. Cards float slightly.
- Ambient world motion at low intensity: swaying trees, drifting clouds, butterflies, spinning windmill (already prototyped in the HTML preview). Never distracting during a task.
- Respect "reduce motion": keep the game playable and calm with ambient motion off.

### Sound and feedback

- Every tap gives a soft sound plus a visual response. No harsh buzzers, no red X, no "Correct!" text (product rules still apply).

### Color tokens (starting values, tune in M0.2)

- Letter colors: ر `#7B3FE4`, س `#13A777`, م `#F5871F`.
- CTA gradient `#FFB52E` to `#FF7A18`, edge `#C4560B`.
- Ink `#2A1B54`, paper `#FFF8EC`, glass `rgba(255,255,255,.82)`.
- Purple environment: `#2B1B6B` to `#5B2FB8`.

### Typography

- Cairo 800–900 for headings, letters and buttons; Cairo 600 for small labels. Letters shown large with a fatha, never clipped at the line height. Set explicit line height so harakat are never cut.

### Layout

- Design for 16:9 landscape and scale to tablet. Use a safe-area-aware layout, a fixed design-resolution scale for game scenes, and flexible layout for menus.

## F. M0.2 — Design system and shell (prompt scope)

Build only:

- `lib/app/theme/`: color tokens, text styles (Cairo), spacing, radii, shadows, durations and curves.
- Reusable widgets: `PrimaryButton` (pressable pill), `GlassIconButton`, `StarChip`, `BadgePill`, `ContentCard` (rounded, shadow, label tab), `SceneBackground` (gradient plus slow ambient shapes), `PathTrail` (9 stops, data-driven, no game logic).
- A temporary Design Gallery screen that shows all components, each with a pressed state, in RTL, landscape.
- Widget tests for the components. Golden or screenshot checks on one iOS and one Android size.
- `docs/design_system.md` listing tokens and components.

Do not build game logic, engines, Thaloob rendering or audio. Safe-area handling and the reduce-motion switch are part of this milestone.

## G. Open items still to decide

- Thaloob animation: Rive rig from the client's layered SVGs vs a code-driven puppet. Decide before the Thaloob milestone. Spike first: import the client's SVG parts into Rive and check that layers and gradients survive.
- Ear-check of all reused audio (`SOURCE_MAP` "verified by ear" is NO for everything). Rename `FTH-01-SUCCESS-SHORT` and `FTH-01-SUCCESS` if their lengths are swapped.
- Missing assets: music bed, short SFX set, a dedicated hint line, brush and basket props.
- Confirm with the client: basket game as a Pop & Catch variant; intro clips as Rive scenes.
