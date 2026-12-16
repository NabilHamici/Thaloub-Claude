# Adventure Path UI inventory

Source: `docs/reference/adventure_path.html` (Claude preview for رَسَمَ).
Design space: **1280×720** landscape, RTL, Cairo.

**Not in app:** `#dev` PREVIEW bar; iris `<small>` note; stand-in fox SVG (use repo Thaloob); cold-read screen (later).

## World
| Element | Exact values |
|---|---|
| Stage bg | `radial-gradient(90% 80% at 72% 8%, #4B2BB4 0%, #2E1A6B 42%, #190E3D 100%)` |
| Orb 1 | 520×520, right 120, top −160, `#7C4DFF`, blur 60, opacity .55 |
| Orb 2 | 420×420, left −100, bottom −60, `#FF7A18`, opacity .28 |
| Orb 3 | 360×360, right −80, bottom 60, `#13A777`, opacity .22 |
| Stars | 42, random in 1280×380, twinkle 3.2s, every 5th 9×9 |
| Ghost ر | right 520, top 300, 150px, `#7B3FE4` opacity .12 |
| Ghost س | right 140, top 560, 120px, `#13A777` opacity .1, delay −5s |
| Ghost م | left 420, top 80, 130px, `#F5871F` opacity .1, delay −9s |
| Hills | 3 paths `#26145E` / `#1E0F4E` / `#170B3D`, height 230 |

## Top bar
| Element | Values |
|---|---|
| Back | `.round` 62 glass, chevron (flip for RTL back) |
| Title | `رَسَمَ` 56 / 900, stacked shadow `0 4 #6D3FD0, 0 8 #4A2A9E, 0 14 24 rgba(10,5,40,.55)`, line-height 1.5 |
| Star pill | same as Home (gradient `#FFC24A→#FF9A1F`, edge `#C4560B`) |

## Painting frame `#frame`
| | |
|---|---|
| Position | left 40, top 150, 300×234, rotate −2° |
| Regions | ر (`#7B3FE4`) at progress≥2; س (`#13A777`) ≥4; م (`#F5871F`) ≥6 |
| Done | gold glow + sparkles when progress≥9 |

## Trail
| | |
|---|---|
| Positions | `px=1190-95*i`, `py=450+26*sin(i*1.15+.6)`; end `[360,430]` |
| Segments | Catmull-Rom → cubic; base dash `1 20` rgba white .22 w8; paint w20 colour by step |
| Nodes | clip = 76 round + letter + play badge; game = 88 rounded-rect 30 + icon |
| States | done=check; current=gold ring bob 1.5s; lock=desat .25 bright .62 + lock badge |

## Steps (data)
1 clip رَ · 2 game run · 3 clip سَ · 4 game balloon · 5 clip مَ · 6 game basket · 7 game three · 8 game join · 9 game trail

## Thaloob / dock / iris
| | |
|---|---|
| Bubble | `ساعِدْني!` → idle `هَيّا نَلْعَبْ!` / done `رَسَمْنا!` |
| Hop | 700–900 ms cubic-bezier(.3,0,.5,1) arc |
| Dock | bottom 22, CTA h80 fs40, round 56 |
| CTA labels | `هَيّا نُكْمِل` / `مَرَّةً أُخْرى` |
| Iris | same as Home: `#FFB52E`, 1.5s, cubic-bezier(.6,0,.3,1) |

## HTML → Flutter
| HTML | Flutter |
|---|---|
| `#world` | `SceneBackgroundNabil` |
| `#top` / `.ttl` / `.pill` / `#back` | Stack + `Text` + `StarChipNabil` + `RoundIconButton` |
| `#frame` | `PaintingFrame` |
| `#trail` / `#nodes` | `PathCardRail` + `PathStepCard` (Lingokids-style; trail widgets kept as legacy) |
| `#fx` / `#say` | `ThaloobView` + `SpeechBubble` (hop via `AnimatedPositioned`) |
| `#dockpill` / `#cta` / `#sound` | `GlassPill` + `BigCtaButton` + `RoundIconButton` |
| `#iris` | `IrisPageRoute` (from Home) + `IrisOverlay` (step complete) |
| Stand-in `#fox` | **Do not port** — `CodeThaloobController` / `ThaloobView` |
| `#dev` | omitted |
