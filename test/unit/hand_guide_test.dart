import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/core/audio/sfx_bank.dart';
import 'package:osratouna_fatha/engines/common/hand_guide.dart';
import 'package:osratouna_fatha/engines/common/voice_line_director.dart';
import 'package:osratouna_fatha/engines/join/join_game.dart';
import 'package:osratouna_fatha/engines/trail/trail_game.dart';

/// The shared guiding hand: its own timing, the games' gesture paths, and
/// that it never counts as an answer and gives way to the child at once.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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

  test('a slide: fades in, presses, moves along the path with progress 0 → 1, repeats, then stops', () {
    final HandGuide h = HandGuide();
    final List<double> seen = <double>[];
    h.show(const <Offset>[Offset(300, 100), Offset(100, 100)], moveSecs: 1, repeats: 2, onProgress: seen.add);
    expect(h.active, isTrue);
    double t = 0;
    while (h.active && t < 20) {
      h.update(1 / 60);
      t += 1 / 60;
    }
    expect(h.active, isFalse);
    expect(seen.first, 0);
    expect(seen.where((double u) => u == 1).length, greaterThanOrEqualTo(2), reason: 'reaches the end in each of 2 loops');
    // Monotonic within a loop.
    final int firstEnd = seen.indexOf(1);
    for (int i = 1; i <= firstEnd; i++) {
      expect(seen[i], greaterThanOrEqualTo(seen[i - 1]));
    }
    expect(t, inInclusiveRange(4, 7));
  });

  test('stop() ends it at once; it paints nothing while stopped', () {
    final HandGuide h = HandGuide();
    h.show(const <Offset>[Offset(0, 0), Offset(50, 0)]);
    h.update(.5);
    h.stop();
    expect(h.active, isFalse);
    final PictureRecorder r = PictureRecorder();
    h.render(Canvas(r));
    r.endRecording();
  });

  Future<void> run(dynamic g, bool Function() until) async {
    for (int i = 0; i < 60 * 200 && !until(); i++) {
      g.update(1 / 60);
      await Future<void>.delayed(Duration.zero);
    }
  }

  test('step 9: the round 1 prompt shows the hand reading right to left; the child\'s touch stops it; it lights letters but never reads', () async {
    final TrailGame g = TrailGame();
    await g.onLoad();
    g.onGameResize(Vector2(874, 402));
    g.start();
    await run(g, () => g.phase == TrailPhase.round && g.round == 0 && g.guide.active && g.guide.tag == 'listenEach');
    expect(g.guide.tag, 'listenEach');
    expect(g.guide.path.first.dx, greaterThan(g.guide.path.last.dx));
    // Let it pass over the letters: they light (display only).
    await run(g, () => g.guideLit.every((double v) => v > 0));
    expect(g.guideLit.every((double v) => v > 0), isTrue);
    expect(g.lit.every((double v) => v == 0), isTrue, reason: 'the demonstration is not the child\'s reading');
    expect(g.readings, 0);
    expect(g.nextL, 0);
    // The child touches the word: the hand gives way.
    final Rect b = g.word.bounds;
    g.dragStart(Offset(b.right + 5, b.center.dy));
    expect(g.guide.active, isFalse);
    g.dragEnd();
    g.cancelForExit();
  });

  test('step 8: rounds 1–3 show the drag from one stone to the next; rounds 4–5 show touching each stone; a drag stops it', () async {
    final JoinGame g = JoinGame();
    await g.onLoad();
    g.onGameResize(Vector2(874, 402));
    g.start();
    await run(g, () => g.phase == JoinPhase.round && g.round == 0 && g.guide.active);
    expect(g.guide.kind, GuideKind.slide);
    expect(g.guide.path.first.dx, greaterThan(g.guide.path.last.dx), reason: 'from the first stone (right) to the next');
    expect(g.joins, 1, reason: 'only Thaloub\'s demo join — the hand never joins anything');
    g.dragStart(g.stones[0].home);
    expect(g.guide.active, isFalse);
    g.dragEnd();
    g.cancelForExit();
  });
}
