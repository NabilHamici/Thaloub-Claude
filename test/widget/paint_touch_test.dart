import 'package:flame/game.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/core/audio/sfx_bank.dart';
import 'package:osratouna_fatha/engines/common/voice_line_director.dart';
import 'package:osratouna_fatha/engines/paint/paint_game.dart';

/// Real Flutter taps on the real GameWidget (gesture recognisers, Flame's
/// dispatch, the camera's screen→world conversion) on a phone-sized screen:
/// listen-again, a wrong bubble, the right bubble.
void main() {
  setUp(() {
    AudioManager.instance.resetSessionForTest();
    SfxBank.debugHook = (String e, String p, double v) {};
    VoiceLineDirector.debugPlay = (VoiceLine v) async {};
  });
  tearDown(() {
    VoiceLineDirector.debugPlay = null;
    SfxBank.debugHook = null;
    AudioManager.instance.resetSessionForTest();
  });

  testWidgets('finger taps: listen again, wrong, right', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(874 * 3, 402 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final PaintGame g = PaintGame();
    await tester.pumpWidget(Directionality(textDirection: TextDirection.ltr, child: GameWidget<PaintGame>(game: g)));
    await tester.pump();
    await g.loaded;
    g.start();
    Future<void> frames(double secs) async {
      for (int i = 0; i < (secs * 60).round(); i++) {
        await tester.pump(const Duration(microseconds: 16667));
      }
    }

    Offset screen(Offset world) {
      final Vector2 v = g.camera.localToGlobal(Vector2(world.dx, world.dy));
      return Offset(v.x, v.y);
    }

    for (int i = 0; i < 9000 && !(g.phase == PaintPhase.round && g.round == 1 && g.canTap); i++) {
      // Answer round 0 by finger too, once it is ready.
      if (g.phase == PaintPhase.round && g.round == 0 && g.canTap && g.stars == 0) {
        await tester.tapAt(screen(g.bubbles.firstWhere((PaintBubble b) => b.letter == g.target).pos));
      }
      await frames(1 / 60);
    }
    expect(g.round, 1);
    expect(g.stars, 1, reason: 'round 0 answered by a real tap');
    await tester.tapAt(screen(g.layout.replay));
    await frames(.2);
    expect(g.replays, 1);
    final PaintBubble wrong = g.bubbles.firstWhere((PaintBubble b) => b.letter != g.target);
    await tester.tapAt(screen(wrong.pos));
    await frames(.2);
    expect(g.wrongs, 1);
    expect(g.stars, 1);
    await frames(1.2);
    await tester.tapAt(screen(g.bubbles.firstWhere((PaintBubble b) => b.letter == g.target).pos));
    await frames(3);
    expect(g.stars, 2);
    g.cancelForExit();
    await tester.pumpWidget(const SizedBox());
  });
}
