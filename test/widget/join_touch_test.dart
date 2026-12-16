import 'package:flame/game.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/core/audio/sfx_bank.dart';
import 'package:osratouna_fatha/engines/common/voice_line_director.dart';
import 'package:osratouna_fatha/engines/join/join_game.dart';

/// Real Flutter gestures on the real GameWidget (gesture arena, Flame's tap
/// and drag dispatch, the camera's screen→world conversion) on a
/// phone-sized screen: a finger drag that links two stones, listen-again,
/// tap-tap linking, a drag that snaps, and the home button.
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

  testWidgets('finger drag, tap-tap, listen again, a snap, then home', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(874 * 3, 402 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    bool home = false, completed = false;
    final JoinGame g = JoinGame(onHome: () => home = true, onComplete: () => completed = true);
    await tester.pumpWidget(Directionality(textDirection: TextDirection.ltr, child: GameWidget<JoinGame>(game: g)));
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

    Future<void> fingerDrag(int a, int b) async {
      final Offset from = screen(g.stones[a].pos), to = screen(g.stones[b].pos);
      final TestGesture f = await tester.startGesture(from);
      for (int i = 1; i <= 20; i++) {
        await f.moveTo(Offset.lerp(from, to, i / 20)!);
        await tester.pump(const Duration(milliseconds: 25));
      }
      await f.up();
      await tester.pump();
    }

    Future<void> waitRound(int r) async {
      for (int i = 0; i < 12000 && !(g.phase == JoinPhase.round && g.round == r && g.canTap && g.voice.idle && !g.locked); i++) {
        await frames(1 / 60);
      }
      expect(g.round, r, reason: '${g.beats}');
    }

    // Round 1: a real finger drag from سَ to مَ.
    await waitRound(0);
    await fingerDrag(0, 1);
    expect(g.beats, contains('drag:0'));
    expect(g.link, <int>[1], reason: 'the drag linked them: ${g.beats}');

    // Round 2: listen again, then tap مَ, tap سَ.
    await waitRound(1);
    expect(g.stars, 1);
    await tester.tapAt(screen(g.layout.replay));
    await frames(.2);
    expect(g.replays, 1);
    await tester.tapAt(screen(g.stones[0].pos));
    await frames(.1);
    expect(g.selected, 0);
    await tester.tapAt(screen(g.stones[1].pos));
    await frames(.1);
    expect(g.link, <int>[1]);

    // Round 3: a finger drag from رَ to سَ snaps (a discovery).
    await waitRound(2);
    await fingerDrag(0, 1);
    expect(g.link, <int>[-1]);
    expect(g.wrongs, 0);
    await frames(3);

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
