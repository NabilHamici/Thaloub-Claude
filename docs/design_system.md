# Design system (M0.2)

Tokens live in `lib/app/theme/`. Widgets in `lib/app/widgets/`. Screens must not hard-code colours, sizes, or fonts.

## Colour tokens (`AppColors`)

| Token | Value | Role |
|---|---|---|
| `letterRa` | `#7B3FE4` | Letter ر |
| `letterSin` | `#13A777` | Letter س |
| `letterMim` | `#F5871F` | Letter م |
| `ctaStart` → `ctaEnd` | `#FFB52E` → `#FF7A18` | Primary CTA fill |
| `ctaEdge` | `#C4560B` | CTA bottom edge / press shelf |
| `ink` | `#2A1B54` | Body text |
| `paper` | `#FFF8EC` | Card surfaces |
| `glass` | white @ ~82% | HUD chips / glass buttons |
| `purpleDeep` → `purpleMid` | `#2B1B6B` → `#5B2FB8` | Purple environment |
| Sky / hills / trees | HTML preview palette | `SceneBackground` forest |

## Typography (`AppTypography`)

- Family: **Cairo**
- Display / buttons: weight **800–900**, `height` **1.8**
- Body / labels: weight **600**, `height` **1.55**

## Spacing / radii / motion

- Touch: secondary **56**, primary **72**; CTA press travel **5** dp
- Card radius **32** (28–36 range)
- Entrance **400–700** ms (`easeOutBack`); ambient loop **12** s; CTA pulse **1.8** s

## Components

| Widget | Notes |
|---|---|
| `PrimaryButton` | Orange pill, edge shadow, press-down, optional glow pulse |
| `GlassIconButton` | Round glass, min 56 |
| `StarChip` | Gold star + count; debug long-press → gallery |
| `BadgePill` | e.g. «جديد» |
| `ContentCard` | Rounded card, soft shadow, inner highlight, white label tab |
| `SceneBackground` | Sky, sun breath, clouds, hills, trees, windmill, butterflies, flowers; one `AnimationController`; `RepaintBoundary`; respects reduce-motion |
| `PathTrail` | 9 data-driven stops (3 clip / 6 game); done / current / locked |
| `ThaloobPlaceholder` | Cropped front pose from `FTH-01-THALOOB-PREVIEW.png`; bob + blink transforms |

## Reduce motion

- Platform: `MediaQuery.disableAnimationsOf`
- Gallery: debug Switch override
- Ambient layers freeze; entrances jump to end; CTA/path pulse off

## Visual reference

Forest look matched to Desktop `Thaloob Paint Bubbles.html` (not copied into the repo). Purple environment tokens are available for later shells.
