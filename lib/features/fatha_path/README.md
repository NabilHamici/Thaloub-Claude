# Fatha path — رَسَمَ adventure rail

Lingokids-style horizontal illustrated card path on the night studio world.

- **Screen:** `adventure_path_screen.dart` — top bar + progress + `PathCardRail` (no Thaloob / CTA / painting frame)
- **Step data:** `path_step_data.dart` (titles, footers, `artAsset` paths)
- **Widgets:** `widgets/path_step_card.dart` (stacked colour tile in the step palette + framed illustration + status pill: play / done / locked)
- **Art:** `assets/ui/path_cards/step_0N_*.png`
- **Legacy:** `path_board.dart` / `path_step_scene.dart` / trail widgets kept unused

Home (card or CTA) and every playable step open through `AdventureLaunchRoute` (`lib/app/navigation/adventure_launch_route.dart`): the tapped card lifts off, a sheet in the step's colours rises from the bottom, the illustration lands centre stage with the title, then dissolves into the activity; returning reverses it. Completed games (no replay) still play the same-screen iris overlay.
