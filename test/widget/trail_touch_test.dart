import 'package:flame/game.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/core/audio/sfx_bank.dart';
import 'package:osratouna_fatha/engines/common/voice_line_director.dart';
import 'package:osratouna_fatha/engines/trail/trail_art.dart';
import 'package:osratouna_fatha/engines/trail/trail_game.dart';

/// Real Flutter gestures on the real GameWidget (gesture arena, Flame's tap
/// and drag dispatch, the camera's screen→world conversion) on a
/// phone-sized screen: a finger slide right to left reads the word, a slide
/// the wrong way does not, a tap on listen-again, and the home button.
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

  testWidgets('finger slide reads (right to left only), listen again, then home', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(874 * 3, 402 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    bool home = false, completed = false;
    final TrailGame g = TrailGame(onHome: () => home = true, onComplete: () => completed = true);
    await tester.pumpWidget(Directionality(textDirection: TextDirection.ltr, child: GameWidget<TrailGame>(game: g)));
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

    Future<void> fingerSlide({bool reverse = false}) async {
      final WordGeom w = g.word;
      final Offset r = screen(Offset(w.bounds.right + 10, w.centre.dy)), l = screen(Offset(w.bounds.left - 10, w.centre.dy));
      final Offset a = reverse ? l : r, b = reverse ? r : l;
      final TestGesture f = await tester.startGesture(a);
      for (int i = 1; i <= 24; i++) {
        await f.moveTo(Offset.lerp(a, b, i / 24)!);
        await tester.pump(const Duration(milliseconds: 25));
      }
      await f.up();
      await tester.pump();
    }

    for (int i = 0; i < 12000 && !(g.phase == TrailPhase.round && g.round == 0 && g.canTap && g.quiet); i++) {
      await frames(1 / 60);
    }
    expect(g.round, 0, reason: '${g.beats}');
    // The wrong way first: no reading.
    await fingerSlide(reverse: true);
    expect(g.beats, contains('wrongWay'));
    expect(g.roundDone, isFalse);
    await frames(4);
    // Listen again.
    await tester.tapAt(screen(g.layout.replay));
    await frames(.2);
    expect(g.replays, 1);
    await frames(7);
    // Right to left: رَ … سَ … مَ — read.
    await fingerSlide();
    expect(g.beats.where((String b) => b.startsWith('hit:')).length, greaterThanOrEqualTo(3));
    expect(g.roundDone, isTrue, reason: '${g.beats}');
    await frames(1);
    // The home button leaves without completing, on a second tap (PDF p5:
    // a single stray tap must not leave; the first one arms it).
    final double r = g.hudBtnRadius;
    final Offset homeAt = screen(Offset(g.safeWorld.left + r + 13, g.safeWorld.top + r + 13));
    await tester.tapAt(homeAt);
    await tester.pump();
    expect(home, isFalse, reason: 'one tap does not leave');
    expect(g.exitGuard.armed, greaterThan(0));
    await tester.tapAt(homeAt);
    await tester.pump();
    expect(home, isTrue);
    expect(completed, isFalse);
    expect(g.sound.bank.closed, isTrue);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
  });
}
