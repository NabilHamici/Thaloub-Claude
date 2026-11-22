# M0.1 — Arabic font QA (Cairo)

**Status:** iOS complete · Android **deferred** (client: wait until UI approved on iOS)  
**Font under test:** Cairo (bundled OFL, weight 800 for display samples)  
**Other candidates:** not evaluated — **Cairo chosen** (addendum v2). Reem Kufi / Baloo / Tajawal / Readex / Noto* remain in `assets/fonts/` until removed after the final decision is logged in `docs/decisions.md`.

**Platforms:** iPhone 17 Pro simulator (iOS 26.2), landscape. Android font QA / `PLAT-01` deferred; code stays platform-neutral.

**Strings (logical Unicode only):** رَسَمَ · مَسَكَ · دَفَعَ · وَقَفَ · أَكَلَ · isolated tiles رَ / سَ / مَ · joined سَمَ · هَيَّا نُكْمِل  
**Sizes:** 32 / 72 / 140 sp · `TextStyle.height` **1.55** (<100 sp) / **1.8** (≥100 sp)

**Unit test:** `test/unit/font_qa_strings_test.dart` — fatha U+064E, shadda U+0651, space U+0020; no U+200B/200C/200D; no presentation forms. **Passing.**

---

## Screenshots

| File | Contents |
|---|---|
| `docs/font_qa/ios_cairo.png` | Stitched landscape bands: 32, 72, 140a (رَسَمَ + tiles), 140b (سَمَ), 140c (هَيَّا نُكْمِل) |
| `docs/font_qa/_ios_32.png` … `_ios_140c.png` | Per-band source frames used for the stitch |
| `docs/font_qa/android_cairo.png` | **Deferred** — client hold until UI approved on iOS |

Capture used `--dart-define=FONT_QA_FOCUS=Cairo` and `--dart-define=FONT_QA_BAND=32|72|140a|140b|140c` (one size band per run; no long batch loop).

---

## Pass / fail — Cairo on iOS

| Check | iOS | Android | Notes |
|---|---|---|---|
| Fatha placement (above, not overlapping glyph) | **PASS** | **deferred** | Clear gap above base glyphs at 32 / 72 / 140 |
| Marks not clipped at line height | **PASS** | **deferred** | Requires explicit `height` ≥ **1.8** at 140 sp. Default/`1.0` height will clip. Tile chrome needs top padding ≥ ~12 logical px |
| ر separate in رَسَمَ | **PASS** | **deferred** | Non-joining ر correctly detached from س |
| س+م join (in رَسَمَ and سَمَ) | **PASS** | **deferred** | Smooth medial/final join |
| Isolated tiles look isolated | **PASS** | **deferred** | Drawn as **separate widgets** (`رَ` `سَ` `مَ`), never one continuous string |
| Word spacing (هَيَّا نُكْمِل) | **PASS** | **deferred** | Normal U+0020 advance looks correct (unlike Reem Kufi collapse seen earlier) |
| Appearance at 140 sp | **PASS** | **deferred** | Sharp, readable; shadda+fatha on ي and damma/sukun on نُكْمِل fully visible |

### Failures

None on iOS for the checklist above.

### Fixes applied during QA (keep in product text styles)

1. **`TextStyle.height: 1.8`** for large display Arabic (140 sp class) so harakat are not cut by the line box.  
2. **Isolated teaching letters as separate tiles** — never one shaped string with spaces only.  
3. **Extra top padding inside letter tiles** so fatha is not clipped by the tile border.

---

## Other fonts

| Family | Result |
|---|---|
| Reem Kufi | **Not evaluated** — Cairo chosen (prior M0 note: collapsed spacing / joined-looking final م) |
| Baloo Bhaijaan 2 | **Not evaluated** — Cairo chosen |
| Tajawal | **Not evaluated** — Cairo chosen |
| Readex Pro | **Not evaluated** — Cairo chosen |
| Noto Kufi Arabic | **Not evaluated** — Cairo chosen |
| Noto Naskh Arabic | **Not evaluated** — Cairo chosen |

Do not silently switch fonts if a future Cairo device fails — report with screenshot and cause (`OSRATOUNA_CONTEXT_ADDENDUM_v2.md` §B).

---

## Known gaps

1. **Android column deferred** by client until UI is approved on iOS (`PLAT-01` / `android_cairo.png` not required yet). Code stays platform-neutral.  
2. Single `Cairo.ttf` in `pubspec` — `FontWeight.w800` may synthesize on some platforms; confirm real 800/900 files if the client requires exact black weight.
