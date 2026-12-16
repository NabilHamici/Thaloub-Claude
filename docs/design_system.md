# Design system (M0.2 → Task 2 premium)

Tokens: `lib/app/theme/`. Widgets: `lib/app/widgets/`. Screens must not hard-code colours, sizes, or fonts.

**SoT:** `docs/reference/home_premium.html`

## Colour tokens (`AppColors`)

| Token | Value | Role |
|---|---|---|
| `letterRa` / `letterSin` / `letterMim` | `#9A6BFF` / `#22D3A0` / `#FFA33F` | Letter gems + path |
| `gold` | `#FFD36B` | Eyebrows |
| `ctaHighlight` → `ctaEnd` | `#FFC247` → `#FF7A18` | Primary CTA |
| `glassFill` / `glassBorder` | white @ 15%→4.5% / 18% | Frosted panels |
| `stageTop` → `stageBottom` | `#170D4C` → `#09051F` | Aurora stage |
| Hills / rim / disc / halo | HTML hill + pedestal palette | `SceneBackground` + hero |

## Typography (`AppTypography`)

- Family: **Cairo**
- Display / buttons: weight **800–900**, `height` **1.8**
- Body / labels: weight **600–700**, `height` **1.55**
- Also: `eyebrow`, `homeTitle`, `wordHero`, `meta`

## Components

| Widget | Notes |
|---|---|
| `SceneBackground` | Aurora blobs, stars, fireflies, rimmed hills; one clock; RepaintBoundaries |
| `GlassCard` | Frosted panel + gradient border + top highlight; `useBlur` fallback |
| `GlassIconButton` | Round glass HUD |
| `StarChip` | Glass pill + gold star coin |
| `GemLetter` | Glossy floating letter orb |
| `PrimaryButton` | Orange pill, sweep, pulse, press shelf |
| `PathTrail` | Glass bar, RTL 9 stops, captions, lock + current ring |
| `Eyebrow` | Gold label + hairlines |
| `DesignStage` | 1280×720 fit |
| `ContentCard` / `BadgePill` | Kept for gallery / older surfaces |

## Thaloob

Home talks only to `ThaloobController`. Current renderer: `CodeThaloobController` + `ThaloobView` (layered FRONT SVG). See `docs/rive_animator_brief.md`.
