import 'package:flame/game.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/engines/common/voice_line_director.dart';
import 'package:osratouna_fatha/engines/ma_factory/ma_factory_game.dart';

/// Real Flutter touch gestures on the real GameWidget (gesture recognisers,
/// Flame's event dispatch, the camera's screen→world conversion): hold the
/// left half → the cart goes left; slide to the right half → right; lift →
/// it stops. Phone-sized landscape screen.
void main() {
  setUp(() {
    AudioManager.instance.resetSessionForTest();
    AudioManager.instance.debugRunnerPlayHook = (String p, String c) async {};
    VoiceLineDirector.debugPlay = (VoiceLine v) async {};
  });
  tearDown(() {
    VoiceLineDirector.debugPlay = null;
    AudioManager.instance.resetSessionForTest();
  });

  testWidgets('finger: left, slide right, two fingers, lift', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(874 * 3, 402 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final MaFactoryGame g = MaFactoryGame();
    await tester.pumpWidget(Directionality(textDirection: TextDirection.ltr, child: GameWidget<MaFactoryGame>(game: g)));
    await tester.pump();
    await g.loaded;
    g.start();
    Future<void> frames(double secs) async {
      for (int i = 0; i < (secs * 60).round(); i++) {
        await tester.pump(const Duration(microseconds: 16667));
      }
    }

    // Lines finish at once here; let the game reach its play phase.
    for (int i = 0; i < 600 && g.phase != MaFactoryPhase.play; i++) {
      await frames(1 / 60);
    }
    expect(g.phase, MaFactoryPhase.play);
    g.items.clear();

    // Hold the left half of the screen.
    final double x0 = g.cartWorldX;
    final TestGesture f = await tester.startGesture(const Offset(874 * .2, 402 * .6), pointer: 1);
    await frames(1.8);
    g.items.clear();
    expect(g.wantDir, -1, reason: 'left half asks for left');
    expect(g.speed, lessThan(-150), reason: 'moving left');
    expect(g.cartWorldX, lessThan(x0 - 100), reason: 'the cart really moved left');

    // Slide the same finger across to the right half.
    await f.moveTo(const Offset(874 * .55, 402 * .6));
    await f.moveTo(const Offset(874 * .8, 402 * .6));
    await frames(2.5);
    g.items.clear();
    expect(g.wantDir, 1);
    expect(g.speed, greaterThan(150), reason: 'now moving right');

    // A second finger on the left takes over; lifting it hands back.
    final TestGesture f2 = await tester.startGesture(const Offset(874 * .1, 402 * .7), pointer: 2);
    await frames(.1);
    expect(g.wantDir, -1);
    await f2.up();
    await frames(.1);
    expect(g.wantDir, 1);

    // Lift: the cart stops and stays stopped.
    await f.up();
    await frames(.6);
    expect(g.holding, isFalse);
    expect(g.speed, 0);
    final double rest = g.cartWorldX;
    await frames(1);
    expect(g.cartWorldX, rest);

    // A quick tap on the right half: a small nudge right.
    await tester.tapAt(const Offset(874 * .85, 402 * .6));
    await frames(1.5);
    expect(g.cartWorldX - rest, inInclusiveRange(5, 120));
    expect(g.speed, 0);
    g.cancelForExit();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
  });
}
