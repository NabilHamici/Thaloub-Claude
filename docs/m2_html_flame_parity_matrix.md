# M2-A — HTML ↔ Flame Parity Matrix

**Status:** Audit only. No implementation changes in this stage.  
**Date:** 2026-11-26  
**Authoritative reference:** `assets/games/thaloob_run.html` (also mirrored at `docs/reference/thaloob_run.html`)  
**Native targets:** `lib/engines/clip/ra_clip_game.dart`, `lib/engines/thaloob_run/*`, `lib/character/thaloob/*`, `lib/features/ra_run/*`

## Classification

| Tag | Meaning |
|---|---|
| **MATCHED** | Behaviour and visible result match the HTML within normal Flutter/Flame limits |
| **PARTIAL** | Present, but missing substantial detail, timing, or secondary effects from the HTML |
| **MISSING** | Present in HTML; absent from native |
| **DIFFERENT** | Native does something else (wrong asset, timing, colours, or simplified substitute) |

Do **not** treat a basic approximation as MATCHED.

---

## Shared foundations

| Feature | HTML implementation | Current Flame implementation | Gap | Required native implementation | Verification |
|---|---|---|---|---|---|
| Design stage 1280×720 contain-fit | `fit()` → `scale(min(iw/1280, ih/720))` on `#stage` | `GameDesignStage` + `FixedResolutionViewport(1280,720)` + top-left viewfinder | Low after M1.1 | Keep; do not regress | Widget tests in `test/widget/game_viewport_test.dart`; sim landscape |
| Offline fonts | Google Fonts CDN `Cairo` (network) | Bundled Cairo family | DIFFERENT source, MATCHED intent | Keep offline Cairo; never depend on CDN | Airplane Mode render |
| Thaloub SVG artwork | Full front+side layered SVG in `#rigRoot` | `ThaloobAssets` + `paintThaloobRig` / `ThaloobFlameComponent` | PARTIAL (poses OK; clip-specific dust/IK/brush usage incomplete) | Keep shared rig; extend scene drivers, do not replace puppet | Side-by-side pose stills |
| Pose vocabulary | `idle/wave/talk/hmm/point/paint/giggle/cheer/jumpUp/run/stumble/leap` | Same map in `thaloob_rig.dart` `kPoseView` / `applyPose` | MATCHED for core poses | Preserve; add any missing clip-only micro behaviours | Pose unit/golden tests |
| Production runtime | HTML/JS in browser or WebView preview | Flame/Dart only for steps 1–2 | MATCHED architecture goal | Keep; leave HTML as reference only | No WebView on path steps 1–2 |

---

## A. Step 1 — Letter introduction (`clip`)

### A0. Timeline / camera / cuts

| Feature | HTML implementation | Current Flame implementation | Gap | Required native implementation | Verification |
|---|---|---|---|---|---|
| Timeline length | `END=15.9` | `RaClipGame.end = 15.9` | MATCHED | Keep | Scrub/log `clipT` |
| Hard cuts | `CUTS=[5.0, 8.2, 11.6]` → shots 1–4 via `shotOf` | Same cuts / `shotOf` | MATCHED | Keep | Shot boundary tests |
| Cinematic camera | `cam` group: shot1 `z=1+.04*seg(0,5)`; shot2 `cx=700+20*seg`, `cy=400-6*seg`, `z=1.3+.06*seg`; shot3/4 gentle `z` | **No camera transform** — world drawn at identity | **MISSING** | Port `renderClip` camera (`translate(640,360) scale(z) translate(-cx,-cy)`) as Flame viewfinder or scene transform | Timeline screenshots t≈2 / 6 / 9 / 13 |
| Colour stingers on cuts | `stg(q)` three skewed bands `#7B3FE4/#FFB52E/#13A777` at each CUT ±0.3/0.6 | End-only stinger via `stingerQ` at 15.6 | **PARTIAL** — mid-cut stingers missing | Drive `stg` from CUT proximity every frame like HTML | Visual at t≈5.0, 8.2, 11.6 |
| Final stinger / handoff | `startFinal` at 15.6; `stg` over ~0.75s; then `playRun` or `complete` | `stingerQ` then `onComplete` | PARTIAL (no mid-band timing parity with `FINAL`/`stg` coupling) | Match `FINAL`/`stg` timing curve | End transition recording |
| Easing library | `E={lin,in,out,io,back}`; `seg`; `spring(t,t0,f,d)`; `bump(t,t0)` | Only simple easeOut / opacity lerps | **MISSING** helpers | Port easing helpers; use HTML timings verbatim | Unit tests for spring/bump/seg |

### A1. Background / atmosphere

| Feature | HTML implementation | Current Flame implementation | Gap | Required native implementation | Verification |
|---|---|---|---|---|---|
| Cream radial studio BG | `#bgG` radial `#FFFBF0→#FFF1D6→#FFE2B8` | Similar radial in `_ClipScene` | MATCHED | Keep | Still |
| Floor ellipse wash | `<ellipse cx=640 cy=650 rx=980 ry=120 fill=#FFC27A opacity=.28>` | **MISSING** | **MISSING** | Draw floor wash | Still |
| Floating shapes `SH[14]` | Types c/r/t/p/s/d/w; spring pop; bob; camera parallax; spin | 5 fixed translucent circles, simple bob | **PARTIAL** | Port full `SH` set + shapes + parallax + spring entrance | Timeline stills |
| Hero blob | `#blob` radius spring; colour/pos per shot (`#FFE7A0` / `#FFD6E0` / `#E6DAFF`) | **MISSING** | **MISSING** | Animate blob with shot rules | Shot 1–4 stills |

### A2. Letter رَ presentation

| Feature | HTML implementation | Current Flame implementation | Gap | Required native implementation | Verification |
|---|---|---|---|---|---|
| Stroke path | `LP='M124 -176C…'` | Same cubic path | MATCHED geometry | Keep | Overlay compare |
| Extruded depth strokes | 6 offset purple outline paths in `#lExt` | Single flat stroke | **MISSING** | Multi-layer stroke stack | Close-up |
| Dash draw reveal | `stroke-dashoffset` via `seg(t,.3,1.25,E.io)` + `LEN` | Opacity fade 1.3→2.2 | **DIFFERENT** | True dash-length reveal | Frame scrub .3–1.25 |
| Pulse scale on sound beats | `PULSES=[1.3,5.4,6.2,7.0,14.4]` → `bump` scale | No pulse | **MISSING** | Apply bump scale | Beats |
| Spring fill scale after draw | `spring(t,1.3,13,6)` → sc2 | Linear opacity only | **MISSING** | Spring scale | t≈1.3–2.5 |
| Letter shadow | `#lShadow` opacity/rx tracks letter | **MISSING** | **MISSING** | Ellipse shadow | Still |
| Fatha stroke | Animated drop via `spring` (1.35 / shot4 11.7); gold | Simple line opacity 2.0→2.6 | **PARTIAL** | Match spring + path geometry from `#fatha` | Close-up |
| Sparkles `#lSpark` | Opacity after 1.3; hidden shot3 | **MISSING** | **MISSING** | Port sparkle dots | Still |
| Expanding rings | `RING_T` same as pulses; 3 ring els | **MISSING** | **MISSING** | Rings on letter pulses | Beats |
| Shot4 letter relocate | Move to (880,360), scale `.88*spring(11.6…)` + cheer wobble rot | Letter stays ~520,365 | **MISSING** | Relocate/scale/wobble | Shot4 |
| Hide letter on shot3 | `show=sh!==3` | Letter may still show via reveal flags | **DIFFERENT** | Hide during pomegranate/word shot | Shot3 |

### A3. Pomegranate + word card (shot 3)

| Feature | HTML implementation | Current Flame implementation | Gap | Required native implementation | Verification |
|---|---|---|---|---|---|
| `#fruitG` pomegranate SVG | Drop from y=-300 with `E.in`, squash/stretch land, wobble | **MISSING** (only flat word text) | **MISSING** | Full fruit body + shadow + land squash | Shot3 open |
| Word split `رُ` + `مّانة` | `#wRa` purple spring; `#wRest` clip wipe; gold `#hlBar` | Single string `رُمّانة` opacity fade | **DIFFERENT** | Split glyphs, clip wipe, highlight bar | Shot3 mid |
| Word measure | `getComputedTextLength` into `WR` | Fixed layout | PARTIAL | Layout with Cairo metrics | RTL QA |
| Word ring pulse ~9.5 | ringEls[2] around `رُ` | **MISSING** | **MISSING** | Ring | t≈9.5–10.5 |

### A4. Shot 2 speech UX

| Feature | HTML implementation | Current Flame implementation | Gap | Required native implementation | Verification |
|---|---|---|---|---|---|
| Sound-wave paths | Three waves per pulse at 5.4/6.2/7.0 from Thaloob | **MISSING** | **MISSING** | Draw/animate waves | Shot2 |
| Speech token `#tok` | White bubble with `رَ`, spring per pulse | **MISSING** | **MISSING** | Token pop | Shot2 |
| Title chip `حَرْفُ الرَّاء` | Slides in 1.5–2.0 `E.back`; exits before cut1 | **MISSING** | **MISSING** | Title animation | Shot1 |
| Caption `#cap` | 11.9–15.5: `دَوْرُكَ الآن!` → `ممتاز!`, colour swap violet→green | **MISSING** | **MISSING** | Caption | Shot4 |
| Mic UI `#mic` | 12.0–15.5 spring; ring dash progress 12.4–14.4; icon→check | **MISSING** | **MISSING** | Mic + progress + OK | Shot4 |

### A5. Thaloub in clip

| Feature | HTML implementation | Current Flame implementation | Gap | Required native implementation | Verification |
|---|---|---|---|---|---|
| Shot1 entrance run | X 1750→900, side facing -1, tScale 1.4→0.5, land squash | Same positions/poses roughly | PARTIAL (no dust puffs) | Keep cue; add dust | Entrance |
| Dust puffs while running | `burst(...,'puff')` random while 1.9–3.4 | **MISSING** | **MISSING** | Puff particles | Entrance |
| Shot2 talk | X=900 front talk | Present | MATCHED pose driver | Keep | Shot2 |
| Shot3 point/giggle | X=270 U=1.8; giggle hop | Present | MATCHED pose driver | Keep | Shot3 |
| Shot4 hmm→point→cheer | X=330; cheer hop | Present | MATCHED pose driver | Keep | Shot4 |
| Inside camera space | Rig is child of `#cam` so zooms with camera | Rig in world without cam zoom | **MISSING** coupling | Parent character under camera transform | Zoomed shots |

### A6. Clip particles / audio / chrome

| Feature | HTML implementation | Current Flame implementation | Gap | Required native implementation | Verification |
|---|---|---|---|---|---|
| Clip particle system `PF`/`burst`/`pfStep` | Circles + confetti rects; gravity; rotate | **MISSING** in clip (runner has `_Part` only) | **MISSING** | Shared particle component used by clip events | Event bursts |
| Event table `EV` | whoosh/letter+burst/boing/chimes/pop/word+burst/tones/cheer confetti/final | Reduced `_Ev` list; pack/UI SFX substitutes; no bursts/chimes/tones | **PARTIAL / DIFFERENT** | Rebuild EV with visual bursts; map audio to pack files; document unverified | Event log |
| WebAudio tones / speechSynthesis | Explicit in HTML as temporary hooks | Pack/UI wav/m4a (good for production) | DIFFERENT source (desired) | Keep pack audio; match **trigger times**; list gaps | Audio timeline |
| Home control in clip | Round glass home (runner HUD); clip has limited chrome | Circle affordance drawn, tap wiring incomplete vs runner | PARTIAL | Wire home; optional mute | Tap |
| Start gate | `#start` overlay before audio | Flutter `هَيّا نَبْدَأ` overlay | MATCHED intent | Keep | Flow |
| Skip / preview dev buttons | `#dev` clip/run/skip/dir | Not in production (OK) | N/A | Keep out of child build | — |

**Step 1 summary:** Timeline cuts and Thaloub pose cues are the strongest native pieces. Almost all motion-graphics (camera, letter craft, fruit/word card, mic/caption/title, waves/token, rings/sparks/blob/shapes, mid-cut stingers, clip particles) are **MISSING** or **DIFFERENT**.

---

## B. Step 2 — Thaloub Run (`run`)

### B0. Gameplay rules (logic)

| Feature | HTML implementation | Current Flame implementation | Gap | Required native implementation | Verification |
|---|---|---|---|---|---|
| CFG constants | speed 340, gy 590, foxX 930, dir -1, jump v/g, stumble, quota 3 | `RaRunConfig` mirrors | MATCHED | Keep | Unit test |
| Level script | mush/stump/tent/plat/orb/paper bushes/arcs/sign/sunset orb | `buildRaLevel()` mirrors | MATCHED | Keep | Level test |
| Jump / gravity / platforms | `runFrame` physics | Ported `_runFrame` | MATCHED core | Keep; regression after art work | Playthrough |
| Obstacles hitboxes | `OBK` hw/hh | `kRaObstacles` | MATCHED | Keep | Collision tests |
| Orb collect / miss / queueOrb | freeze 1.7, inv, quota→finish gate | Present | MATCHED core | Keep | Collect 3 |
| Teach-jump slow + tap hint | slow <5, target 0.22, `#tapHint` CSS bounce | `tapHint` circle stroke only | **PARTIAL** | Full hand SVG + bounce anim + position | First mush approach |
| Finish dock CTA | gradient pill, sheen, pulse, iris optional | Flat amber rounded rect text | **PARTIAL** | Match dock/cta visuals | End screen |
| Iris transition | `#iris` circle clip 1.5s | App has Flutter iris route; HTML irisTxt not in Flame | PARTIAL (app-level) | Keep Flutter iris; optional in-game parity later | Nav |

### B1. Sky / lighting / atmosphere

| Feature | HTML implementation | Current Flame implementation | Gap | Required native implementation | Verification |
|---|---|---|---|---|---|
| Day sky gradient `#gsky` | CSS linear `#E4FAD2→…→#4FCB74` | Canvas linear similar | MATCHED | Keep | Still |
| Sun disc `#gsun` | 520px radial glow at (1050,40); moves down on sunset | **MISSING** | **MISSING** | Sun layer | Still + sunset |
| God rays `#rays` | Conic-gradient + `rayp` 6s opacity pulse | **MISSING** | **MISSING** | Rays painter/shader | Motion |
| Sunset overlay `#gsky2` | Opacity from progress; sun top `40+260*tn` | Flat colour wash via `sunset` | **PARTIAL** | Full gsky2 + sun motion + orange wash | Late run |
| Fireflies | 18 particles, radial glow, drift | **MISSING** | **MISSING** | `fireflies()` port | Night/forest A/B |
| Falling leaves | 12 leaves, rotate/drift | **MISSING** | **MISSING** | `leaves()` port | Continuous |
| Reduced motion | CSS kills cta/rays anim | `reduceMotion` slows dt | PARTIAL | Also disable rays/pulse | A11y |

### B2. Forest / ground / paper

| Feature | HTML implementation | Current Flame implementation | Gap | Required native implementation | Verification |
|---|---|---|---|---|---|
| Canopy bar + scallops | `#03441C` bar + circles | Present | MATCHED base | Keep | Still |
| Canopy sparkles + vines + leaf clusters | dots, quadratic vines, ellipses | **MISSING** | **MISSING** | Port `canopy()` extras | Close-up canopy |
| Light shaft columns | `rgba(255,255,255,.22)` parallax rects | **MISSING** | **MISSING** | Shafts | Forest A |
| Far/mid tree layers | `treeLayer` + canopyTree highlight blobs | Far/mid trees without highlight blobs | **PARTIAL** | Add pal[1] highlights | Parallax |
| Ground gradient + grass tufts | Present | Present | MATCHED base | Keep | Still |
| Teal path strips | Present | Present | MATCHED base | Keep | Still |
| Path dashes / stitch marks | white rounded dashes on path | **MISSING** | **MISSING** | Dashes | Path |
| Floor flowers | pink/gold flower ellipses scattered | **MISSING** | **MISSING** | Flowers | Ground |
| Bird prop | blue bird with blink | **MISSING** | **MISSING** | Bird draw | Occasional |
| Paper pass pages | cream, blue lines, pink margins, doodles, bush rows, candy edge beads | Cream + blue lines only | **PARTIAL** | Full `paperPass` + doodles + bushes + beads | Paper segment |
| Ribbon trail | Multi-colour `RIBC` + white highlight stroke | Colours differ (`RaRunConfig.ribColors`); no highlight stroke | **DIFFERENT / PARTIAL** | Match HTML `RIBC` + highlight | Running |

### B3. Props / collectibles / VFX

| Feature | HTML implementation | Current Flame implementation | Gap | Required native implementation | Verification |
|---|---|---|---|---|---|
| Mushrooms | Spotted caps, multi sizes | Caps without spots / less detail | **PARTIAL** | Spots + grouping | Obstacle |
| Stump | Gradient, moss patches, growth rings, stroke | Flat stump + top oval | **PARTIAL** | Full stump art | Obstacle |
| Tent / tentlog | Strokes, highlight seam, log caps | Flat tent + log block | **PARTIAL** | Strokes/highlights | Obstacle |
| BushP | Highlight blobs | Three circles only | **PARTIAL** | Highlights | Paper |
| Platform | Grass tufts on top | Flat green/brown bars | **PARTIAL** | Tufts | Plat |
| Sign | Shadow + wood stroke | Board + post simplified | **PARTIAL** | Stroke/shadow | Signs |
| Orb glow | Radial soft glow + white disc + letter | Similar glow | PARTIAL (hint ring OK) | Match radii/colours exactly | Orb |
| Coin flower shape | 8 petal circles + center | Present | MATCHED base | Keep | Coins |
| Gate | 3 arcs + gold star | 3 arcs, **no star** | **PARTIAL** | Add `star()` | Finish |
| Hit wobble | sin wobble on obstacle | Present | MATCHED | Keep | Hit |
| Emit particles | On start / collect | Present | MATCHED base | Keep | Collect |
| Collect burst overlay `#burst` | Big/sm `ر` animation 1.9s | **MISSING** | **MISSING** | Burst overlay | Orb pickup |
| Fly-to-slot letter | `.fly` animates to HUD slot + `nodepop` | Instant slot fill | **MISSING** | Fly + slot pop | Pickup |
| Finish confetti | 60 DOM confetti pieces | **MISSING** | **MISSING** | Confetti | Finish |
| Dust on run | land/dust fields in G | landT squash only; dust unused | **PARTIAL** | Dust puffs | Run/land |

### B4. HUD / chrome

| Feature | HTML implementation | Current Flame implementation | Gap | Required native implementation | Verification |
|---|---|---|---|---|---|
| Home/sound round glass buttons | 62px, border, blur, SVG icons | Dark circles + text glyphs | **PARTIAL** | Glass buttons + icons | HUD |
| Star pill | Gold gradient pill + star SVG + Arabic count | Plain number text | **PARTIAL** | Pill chrome | HUD |
| Slots bar | Blurred green pill, dashed empty, full white+shadow+`nodepop` | Simple rects | **PARTIAL** | Match chrome + anim | Slots |
| Count-in | 200px type, green stacked shadow, `cnt` pop | Large white text | **PARTIAL** | Shadow + pop anim | Start |
| Speech bubble `#say` | White bubble + tail + pop anim | Rounded rect, no tail/pop | **PARTIAL** | Bubble chrome | Speak |
| Dock CTA | Gradient, edge, sheen, pulse | Flat button | **PARTIAL** | Full CTA | End |

### B5. Runner Thaloub

| Feature | HTML implementation | Current Flame implementation | Gap | Required native implementation | Verification |
|---|---|---|---|---|---|
| Run / leap / stumble / cheer / wave | Rig poses + squash landT / asx/asy | Present in `_runFrame` | MATCHED core | Keep | Gameplay |
| Scale `RUN_U=1.5` | Set on playRun | `u: 1.5` | MATCHED | Keep | Still |
| Ground shadow | `#gshadow` ellipse scales with jump | Present in Flame component | MATCHED | Keep | Jump |

**Step 2 summary:** Core runner **mechanics and level script** are largely MATCHED. The **environment art density** (sun/rays/fireflies/leaves/canopy vines/flowers/bird/paper doodles), **prop detailing**, and **HUD/VFX polish** (burst, fly-to-slot, confetti, CTA/sheen) are mostly **MISSING** or **PARTIAL**.

---

## C. Exact timing extract (do not reinvent)

### Clip

| Symbol | Value |
|---|---|
| `END` | 15.9 |
| `CUTS` | 5.0, 8.2, 11.6 |
| `PULSES` / `RING_T` | 1.3, 5.4, 6.2, 7.0, 14.4 |
| Letter dash draw | `seg(t, 0.3, 1.25, E.io)` |
| Letter spring fill | `spring(t, 1.3, 13, 6)` |
| Fatha spring | `spring(t, 1.35, 14, 6)` (shot4 uses 11.7) |
| Title in | `seg(t, 1.5, 2.0, E.back)` |
| Title out | `seg(t, 4.7, 5.0, E.in)` |
| Fruit drop | starts ~8.45; `.35s` fall; squash after |
| Word `رُ` spring | `spring(t, 9.0, 13, 6)` |
| Word clip wipe | `seg(t, 9.12, 9.6, E.out)` |
| Highlight bar | `spring(t, 9.4, 12, 7)` |
| Caption window | 11.9–15.5 |
| Mic window | 12.0–15.5; ring fill 12.4 over 2.0s |
| Final | EV 15.6 → `startFinal`; stinger ~0.75s |

### Clip audio events (HTML temporary WebAudio — map to pack in M2-E)

| t | HTML action |
|---|---|
| 0.15 | `SFX.whoosh` |
| 1.3 | `SFX.letter` + burst |
| 3.3 | `SFX.boing` |
| 3.7 | chime 700,880 |
| 5.4 / 6.2 / 7.0 | `SFX.letter` |
| 8.55 | `SFX.pop` |
| 9.1 | chime 523,784 |
| 9.5 | `SFX.word` + burst |
| 10.5 | chime 659,880,1047 |
| 12.0 | tones 440 + 660 |
| 14.4 | chime + dual confetti bursts |
| 15.6 | `startFinal` / whoosh |

Native currently maps a **subset** to `PackAudio` / `UiSfx` and drops chimes, bursts, and several beats.

### Runner

| Symbol | Value |
|---|---|
| Count-in | `٣,٢,١,هَيّا!` at 300 + i×750 ms (HTML `T` timers) |
| Jump | v=1150, g=2500 |
| Stumble | 900 ms, speed 0.35 |
| Teach slow | dd0<520 and slow<5 → target 0.22 |
| Orb freeze | 1.7 s |
| Dock delay | 1500 ms after finish |
| Paper | w0=6100, w1=11600 |
| Sunset factor | `((u - paperW1 + 400) / 2200).clamp(0,1)` |

---

## D. Gap counts (feature rows above)

Approximate tallies from this matrix (shared + A + B):

| Class | Approx. count |
|---|---|
| MATCHED | ~25 |
| PARTIAL | ~35 |
| MISSING | ~40 |
| DIFFERENT | ~8 |

**Verdict:** Native steps 1–2 are a **playable mechanical port**, not visual/animation parity. Step 1 is farther from the HTML than Step 2.

---

## E. Recommended implementation order (for later authorization)

Do **not** start these until M2-A is approved:

1. **M2-B Intro:** easing lib → camera → letter craft → shapes/blob/rings → fruit/word → waves/tok/title/cap/mic → clip particles → cut stingers → audio time map  
2. **M2-C World:** sun/rays/sunset → canopy extras/shafts → fireflies/leaves → ground flowers/dashes → paper doodles/bushes/beads → prop detail pass  
3. **M2-D Effects:** burst overlay, fly-to-slot, confetti, HUD chrome, CTA sheen, dust  
4. **M2-E Audio:** event-by-event pack mapping; mark UNVERIFIED  
5. **M2-F:** paired screenshots + regression tests + final report  

---

## F. Files inspected

**Reference:** `assets/games/thaloob_run.html`, `docs/reference/thaloob_run.html`  
**Native:** `lib/engines/clip/ra_clip_game.dart`, `lib/engines/thaloob_run/thaloob_run_game.dart`, `lib/engines/thaloob_run/run_world_paint.dart`, `lib/features/ra_run/ra_run_config.dart`, `lib/features/ra_run/ra_clip_screen.dart`, `lib/features/ra_run/ra_runner_screen.dart`, `lib/character/thaloob/thaloob_flame_component.dart`, `lib/character/thaloob/thaloob_rig.dart`, `lib/engines/common/game_design_stage.dart`, `lib/engines/common/design_camera.dart`, `lib/core/audio/audio_manager.dart`

---

## G. Explicit non-claims

- This document does **not** claim M2 visual parity.  
- No M2-B+ implementation was started in this stage.  
- Screenshot paired comparison (`docs/m2_visual_comparison.md`) is deferred to **M2-F** after restoration work.  
- HTML WebAudio/speechSynthesis must **not** be reintroduced as production audio.
