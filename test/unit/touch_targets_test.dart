import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/engines/join/join_game.dart';
import 'package:osratouna_fatha/engines/ma_factory/ma_factory_game.dart';
import 'package:osratouna_fatha/engines/ma_intro/ma_intro_game.dart';
import 'package:osratouna_fatha/engines/paint/paint_game.dart';
import 'package:osratouna_fatha/engines/sa_balloons/sa_balloon_game.dart';
import 'package:osratouna_fatha/engines/seen_clip/seen_clip_game.dart';
import 'package:osratouna_fatha/engines/thaloob_run/thaloob_run_game.dart';
import 'package:osratouna_fatha/engines/trail/trail_game.dart';

/// UI-01 / PDF p27: touch targets ≥ 48 dp on phones and landscape tablets.
/// The home button is drawn in world units; on screen it is r × zoom.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    AudioManager.instance.resetSessionForTest();
    final TestDefaultBinaryMessenger bm = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    bm.setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers.global'), (MethodCall call) async => null);
    bm.setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers'), (MethodCall call) async => 1);
  });

  // Phones (landscape) and tablets (landscape), logical px.
  final List<Vector2> sizes = <Vector2>[Vector2(667, 375), Vector2(874, 402), Vector2(932, 430), Vector2(1024, 768), Vector2(1180, 820), Vector2(1366, 1024)];

  final Map<String, (FlameGame, double Function())> games = <String, (FlameGame, double Function())>{};
  final SaBalloonGame b = SaBalloonGame();
  final MaFactoryGame f = MaFactoryGame();
  final PaintGame p = PaintGame();
  final JoinGame j = JoinGame();
  final TrailGame t = TrailGame();
  final MaIntroGame m = MaIntroGame();
  final SeenClipGame s = SeenClipGame();
  final ThaloobRunGame r = ThaloobRunGame();
  games['step 4'] = (b, () => b.hudBtnRadius);
  games['step 6'] = (f, () => f.hudBtnRadius);
  games['step 7'] = (p, () => p.hudBtnRadius);
  games['step 8'] = (j, () => j.hudBtnRadius);
  games['step 9'] = (t, () => t.hudBtnRadius);
  games['step 5'] = (m, () => m.hudBtnRadius);
  games['step 3'] = (s, () => s.hudBtnRadius);
  games['step 2'] = (r, () => r.hudBtnRadius);

  for (final MapEntry<String, (FlameGame, double Function())> e in games.entries) {
    test('${e.key}: home button ≥ 48 dp at every phone and tablet size', () async {
      final FlameGame g = e.value.$1;
      await g.onLoad();
      for (final Vector2 size in sizes) {
        g.onGameResize(size);
        final double zoom = g.camera.viewfinder.zoom;
        final double diameter = 2 * e.value.$2() * zoom;
        expect(diameter, greaterThanOrEqualTo(48), reason: '${e.key} at $size: ${diameter.toStringAsFixed(1)} dp');
      }
    });
  }
}
