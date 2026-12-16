# Home UI inventory — `docs/reference/Nabil.html`

**Date:** 2026-11-23  
**SoT:** `docs/reference/Nabil.html` (approved Home). Design stage **1280×720**, RTL, landscape.  
**Thaloob stand-in in HTML:** discarded. Use repo puppet at `lib/character/thaloob/` (see §Thaloob).

Parsed from `:root`, CSS keyframes, DOM layout, and the bottom `<script>` — not eyeballed.

---

## Tokens (`:root`)

| Token | Value |
|---|---|
| `--night` | `#1B1040` |
| `--dusk` | `#2E1A6B` |
| `--violet` | `#4A2A9E` |
| `--glow` | `#8B5CF6` |
| `--ink` | `#2A1B54` |
| `--paper` | `#FFF8EC` |
| `--gold` | `#FFC93C` |
| `--cta1` / `--cta2` / `--ctaEdge` | `#FFB52E` / `#FF7A18` / `#C4560B` |
| `--ra` / `--sa` / `--ma` | `#7B3FE4` / `#13A777` / `#F5871F` |
| `--font` | Cairo 600–900 |
| Body page bg | `radial-gradient(120% 90% at 70% 10%, #3A2290 → #241353 45% → #150C33)` |
| `#stage` bg | `radial-gradient(90% 80% at 72% 8%, #4B2BB4 → #2E1A6B 42% → #190E3D)` |

---

## World layers (`#world`)

| Element | Exact values |
|---|---|
| Orb `.o1` | 520×520, `right:120 top:-160`, `#7C4DFF`, blur 60, opacity .55 |
| Orb `.o2` | 420×420, `left:-100 bottom:-60`, `#FF7A18`, opacity .28 |
| Orb `.o3` | 360×360, `right:-80 bottom:60`, `#13A777`, opacity .22 |
| Stars | **42** `i.star`, random `left` 0–1280, `top` 0–380; size 6×6 (every 5th: 9×9); `animation: tw 3.2s ease-in-out infinite`; delay random −0…−3.2s |
| `@keyframes tw` | 0/100%: opacity .15 scale .7 → 50%: opacity .95 scale 1.2 |
| Ghost ر | `right:520 top:300`, font 150px, `#7B3FE4`, opacity .12 |
| Ghost س | `right:140 top:560`, font 120px, `#13A777`, opacity .1, delay −5s |
| Ghost م | `left:420 top:80`, font 130px, `#F5871F`, opacity .1, delay −9s |
| `@keyframes drift` | 14s ease-in-out alternate: translateY 0→−26px, rotate −6°→6° |
| Hills SVG | height 230, three paths fills `#26145E`, `#1E0F4E`, `#170B3D` |

---

## Top bar (`#top`)

| Element | Exact values |
|---|---|
| Bar | `inset: 22px 44px auto 44px`, height 80, space-between |
| Avatar | 76×76 circle; gradient `#FFE9C2→#FFC27A`; border 4px `#fff`; shadow `0 8px 20px rgba(10,5,40,.45)`; active scale .92; fox-face SVG (stand-in OK for avatar chrome) |
| Logo | centred absolute; **«أُسْرَتُنا»** 56px/900; text-shadow `0 4px 0 #6D3FD0, 0 8px 0 #4A2A9E, 0 14px 24px rgba(10,5,40,.55)` |
| Star pill | height 62, pad `0 22 0 26`, radius 31; gradient `#FFC24A→#FF9A1F`; color `#4A2300`; shadow `0 6px 0 #C4560B, 0 14px 24px rgba(10,5,40,.4)`; font 30/900 tabular; star SVG 36 |
| Parent round | 62×62; bg `rgba(255,255,255,.12)`; border 2px `rgba(255,255,255,.28)`; blur 8; gear SVG |

---

## Section head (`#head`)

| Element | Exact values |
|---|---|
| Position | `right:56 top:128` |
| H1 | **«مُغامَراتُ الفَتْحَة»** 38px/900; text-shadow `0 3px 0 rgba(10,5,40,.35)` |
| Subtitle | **«حَرْفٌ، ثُمَّ كَلِمَة»** 20px/700 `#C9B8FF` |

---

## Carousel (`#rail`)

| Property | Value |
|---|---|
| Box | `left:372 right:0 top:168 height:372`; overflow-x auto; RTL; flex gap 24; pad `18 56 30 40`; snap `x proximity` |
| Mask | `linear-gradient(90deg, transparent 0, #000 70px)` (fade on end edge) |
| Cards | 4 total: 1 open + 3 locked; 4th peeks; spacer `width:30` at start |
| Card | 256×320, radius 38; inset white ring 5px; shadow `0 22px 34px -10px rgba(8,4,32,.65), inset ring` |
| Hover / active | translateY(−8) scale(1.02) / scale(.96); curve `.2,1.4,.4,1` .35s |
| Open glow | `@keyframes glow` 2.6s: gold outer glow pulse |
| Locked | `filter: saturate(.55) brightness(.82)`; tab `#E4DAF7` / `#6A5A9A` |
| Tag «جَديد» | top-left; gradient `#8B5CF6→#5B2FD0`; edge `#3A1C99`; 20px/900 |
| Lock badge | 58×58 circle; bg `rgba(22,10,60,.78)`; border 3px white .55 |
| Tab | paper/#ink; 34px/900; line-height **1.7**; radius `30 0 0 0` |
| Locked words | مَسَكَ / دَفَعَ / وَقَفَ with gradient pairs in JS `L[]` |
| Wobble | `@keyframes wob` .5s rotate ±3° |

**Card 1 art (export SVG without `<text>`):** sky gradient `#52C8FF→#B8EEFF→#FFF1C9`; sun; clouds; hills `#5ED38F`/`#35B56E`; easel; canvas; letter bubbles at fixed colours **ر `#7B3FE4` / س `#13A777` / م `#F5871F`** (Flutter Text overlay); brush; splash dots; sparkles.

---

## Dock (`#dock` / `#dockpill` / `#cta`)

| Element | Exact values |
|---|---|
| Dock | `left:372 right:0 bottom:44` centred |
| Pill | pad 14×22; radius 64; gradient `rgba(94,58,200,.85)→rgba(58,30,140,.92)`; border 2px white .18; blur 10; gap 26 |
| Sound / restart | same `.round` 62 |
| CTA | height 92, min-width 360, pad 0 54, radius 46; font 44/900; line-height **1.7**; gradient cta1→cta2; shadow `0 8px 0 ctaEdge, 0 18px 26px rgba(120,40,0,.45), inset 0 3px 0 rgba(255,255,255,.55)`; text-shadow `0 3px 0 rgba(150,60,0,.55)` |
| Pulse | 2s ease-in-out: scale 1 ↔ 1.035 |
| Sheen | `::after` 90px wide, skew −18°, `sheen` 3.6s (left −140 → 110%) |
| Active | translateY(6) scale(.98); edge shadow 2px; pulse off |
| Label | **«هَيّا نُكْمِل»** |

---

## Thaloob column (layout only — HTML fox discarded)

| Element | Exact values |
|---|---|
| Pool | `left:12 bottom:18` 360×120; radial paint glow + purple ellipse + colour dots ر/س/م |
| Thaloob slot | `left:14 bottom:30` **350×420** — place **existing** `ThaloobView` here |
| Speech `#say` | `left:176 top:196`; max-width 230; white/#ink; 32px/900; lh **1.5**; pad 12 28 16; radius 30; shadow `0 10px 0 rgba(40,20,90,.18), 0 16px 28px …`; tail `::after`; `@keyframes pop` .5s cubic-bezier(.2,1.6,.4,1) |
| Default text | **«هَيّا نَلْعَبْ!»** |

### Behaviours (JS)

| Trigger | Effect |
|---|---|
| Thaloob tap | giggle + **«هِيهِي!»** + `ui_giggle`; restore bubble ~1.4–1.8s |
| Locked card | wobble + **«قَريبًا!»** + hmm + `ui_nope` |
| Avatar | **«أهلًا!»** + giggle + `ui_pop` |
| Parent | **«للأهل فقط»** + hmm + `ui_nope` |
| Restart | rail scroll start + giggle + **«هَيّا نَلْعَبْ!»** + `ui_pop` |
| Sound | toggle mute; icon opacity 1↔.4 |
| Pointer | `lookAt` eyes follow |
| CTA / open card | iris + `ui_go` (+ `ui_pop`); busy lock |

Bubble reset delay: **~1800 ms** (speak default).

---

## Iris transition (`#iris`)

| Property | Value |
|---|---|
| Colour | `#FFB52E` |
| Duration | **1.5 s** |
| Curve | `cubic-bezier(.6, 0, .3, 1)` |
| Expand | 0 → 40%: circle 0 → ~1200px at tap centre |
| Hold | 40–70%: full cover (swap route underneath) |
| Shrink | 70–100%: circle → 0 at 50% 50% |
| Label | destination word e.g. **«رَسَمَ»**; fade in ~45%, out 65–75%; **no** HTML “next screen” caption |
| Reduced motion | short cross-fade |
| Busy | ignore double taps while running |

---

## Sounds (placeholders)

| Event | HTML synth | App hook |
|---|---|---|
| `ui_pop` | soft pop | `AudioManager` + `placeholder_ui_pop.*` |
| `ui_giggle` | two rising tones | `placeholder_ui_giggle.*` |
| `ui_nope` | low down tone | `placeholder_ui_nope.*` |
| `ui_go` | 4-note chime 523–1047 | `placeholder_ui_go.*` |

Do **not** synthesize oscillators in Dart.

---

## Reduced motion

`@media (prefers-reduced-motion:reduce)` → animation duration ~0.01s / iteration 1. Flutter: `MediaQuery.disableAnimations` / `AccessibilityFeatures`.

---

## Child-facing strings (exact)

| Key | Arabic |
|---|---|
| logo | أُسْرَتُنا |
| sectionTitle | مُغامَراتُ الفَتْحَة |
| sectionSub | حَرْفٌ، ثُمَّ كَلِمَة |
| tagNew | جَديد |
| wordRasama | رَسَمَ |
| wordMasaka | مَسَكَ |
| wordDafaa | دَفَعَ |
| wordWaqafa | وَقَفَ |
| letterRa / Sin / Mim | رَ / سَ / مَ |
| cta | هَيّا نُكْمِل |
| bubblePlay | هَيّا نَلْعَبْ! |
| bubbleGiggle | هِيهِي! |
| bubbleSoon | قَريبًا! |
| bubbleHello | أهلًا! |
| bubbleParents | للأهل فقط |

---

## Thaloob (existing — do not redraw)

| Item | Location |
|---|---|
| Interface | `lib/character/thaloob/thaloob_controller.dart` |
| Rig + poses | `lib/character/thaloob/thaloob_rig.dart` |
| Controller | `lib/character/thaloob/code_thaloob_controller.dart` |
| View | `lib/character/thaloob/thaloob_view.dart` |
| Art | `assets/dev/thaloob_spike/{front,side}/*.svg` + pack SVGs |

| Needed state | In repo? | Notes |
|---|---|---|
| idle (breath, blink, tail) | **Yes** | `applyPose('idle')` |
| wave **looping** on Home | **Partial** | wave pose exists; controller currently auto-returns to idle after ~2.2s — keep pose pinned for Home |
| giggle on tap | **Yes** | |
| hmm (head tilt) | **Yes** | |
| lookAt(pointer) | **Yes** | eye-layer offset; not separate pupil mesh |

Gaps → `docs/open_assets.md`.

---

## HTML element → Flutter widget

| HTML | Flutter |
|---|---|
| `#stage` + fit | `DesignStage` 1280×720 |
| `#world` orbs/stars/ghosts/hills | `SceneBackground` (Nabil variant) |
| `.avatar` | `AvatarButton` |
| `.logo` | `BrandLogo` |
| `.pill` stars | `StarChip` |
| `.round` parent/sound/restart | `RoundIconButton` |
| `#head` | `SectionHeader` |
| `#rail` + `.card` | `AdventureCarousel` + `AdventureCard` |
| `.tag` / `.lock` / `.tab` | parts of `AdventureCard` |
| Letter bubbles | `LetterBubble` + `Text` (Cairo) |
| `#pool` | `PaintPool` |
| `#thaloob` | `ThaloobView` + `CodeThaloobController` |
| `#say` | `SpeechBubble` |
| `#dockpill` | `GlassPill` / `BottomDock` |
| `#cta` | `BigCtaButton` |
| `#iris` | `IrisPageRoute` + `IrisController` |
| Mission stub | `MissionPlaceholderScreen` |
| Audio | `AudioManager` UI-sfx hooks |

---

## Layout anchors (adaptivity)

- Background: full-bleed.  
- Content: Thaloob column **left** (LTR physical ≈ end in RTL stage), carousel + dock **right of ~372px**, top bar full width with safe insets.  
- No horizontal page scroll; rail scrolls internally.  
- Touch ≥ 48 dp (context also asks glass ≥56 / primary ≥72 — honour the stricter for CTA/round).
