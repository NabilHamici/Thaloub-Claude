# Thaloob character

Renderer-agnostic API: `ThaloobController` (`thaloob_controller.dart`).

**Current implementation:** `CodeThaloobController` + `ThaloobView` (layered SVG puppet via `flutter_svg` 2.2.3).

**Later:** swap in a Rive-backed controller that loads `FTH-01-THALOOB.riv` — Home and engines keep calling the same interface.

See `docs/thaloob_animation_spike.md` and `docs/rive_animator_brief.md`.
