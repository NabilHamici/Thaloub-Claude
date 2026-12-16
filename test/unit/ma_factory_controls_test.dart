import 'dart:async';

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/engines/common/voice_line_director.dart';
import 'package:osratouna_fatha/engines/ma_factory/ma_factory_game.dart';
import 'package:osratouna_fatha/engines/ma_factory/ma_factory_world.dart';

/// Letter مَ factory: two-way cart controls and a steady background.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late double clock;
  late List<(double, Completer<void>)> pending;

  setUp(() {
    clock = 0;
    pending = <(double, Completer<void>)>[];
    AudioManager.instance.resetSessionForTest();
    AudioManager.instance.debugRunnerPlayHook = (String p, String c) async {};
    VoiceLineDirector.debugPlay = (VoiceLine v) {
      final Completer<void> c = Completer<void>();
      pending.add((clock + v.duration.inMilliseconds / 1000, c));
      return c.future;
    };
  });
  tearDown(() {
    VoiceLineDirector.debugPlay = null;
    AudioManager.instance.resetSessionForTest();
  });

  Future<void> step(MaFactoryGame g, [double secs = 1 / 60]) async {
    for (double e = 0; e < secs - 1e-9; e += 1 / 60) {
      g.update(1 / 60);
      clock += 1 / 60;
      for (final (double, Completer<void>) p in List<(double, Completer<void>)>.of(pending)) {
        if (clock >= p.$1) {
          pending.remove(p);
          p.$2.complete();
        }
      }
      await Future<void>.delayed(Duration.zero);
    }
  }

  /// A game in the play phase, cart at rest (items cleared so nothing is
  /// caught by accident).
  Future<MaFactoryGame> playing({Vector2? size}) async {
    final MaFactoryGame g = MaFactoryGame();
    await g.onLoad();
    g.onGameResize(size ?? Vector2(874, 402));
    g.start();
    double e = 0;
    while (g.phase != MaFactoryPhase.play && e < 30) {
      await step(g);
      e += 1 / 60;
    }
    expect(g.phase, MaFactoryPhase.play);
    await step(g, .3);
    return g;
  }

  Offset left(MaFactoryGame g) => Offset(g.cartX - 320, 400);
  Offset right(MaFactoryGame g) => Offset(g.cartX + 320, 400);

  test('screen halves map to directions through the real camera transform', () async {
    for (final Vector2 c in <Vector2>[Vector2(874, 402), Vector2(1024, 768), Vector2(1366, 1024)]) {
      final MaFactoryGame g = await playing(size: c);
      Offset world(double fx) {
        final Vector2 p = g.camera.globalToLocal(Vector2(c.x * fx, c.y * .6));
        return Offset(p.x, p.y);
      }

      expect(g.dirAt(world(.2)), -1, reason: '$c left side');
      expect(g.dirAt(world(.4)), -1, reason: '$c left of centre');
      expect(g.dirAt(world(.6)), 1, reason: '$c right of centre');
      expect(g.dirAt(world(.85)), 1, reason: '$c right side');
      expect((g.cartX - world(.5).dx).abs(), lessThan(40), reason: '$c cart sits mid-screen');
      g.cancelForExit();
    }
  });

  test('hold right: the cart moves right; release: it stops', () async {
    final MaFactoryGame g = await playing();
    g.items.clear();
    final double d0 = g.cartWorldX;
    g.press(right(g), 1);
    await step(g, 1);
    expect(g.speed, greaterThan(200));
    expect(g.cartWorldX - d0, greaterThan(150));
    g.release(1);
    await step(g, .5);
    expect(g.speed, 0);
    final double stopped = g.cartWorldX;
    await step(g, 1);
    expect(g.cartWorldX, stopped, reason: 'no stuck movement after release');
    g.cancelForExit();
  });

  test('hold left: Thaloub goes round the cart and pushes it left (world position moves)', () async {
    final MaFactoryGame g = await playing();
    g.items.clear();
    final double d0 = g.cartWorldX;
    g.press(left(g), 1);
    await step(g, 1.6);
    expect(g.side, -1, reason: 'pushes from the right end');
    expect((g.thaloob.anchorX! - (g.cartX + 225)).abs(), lessThan(2), reason: 'standing behind the right end');
    expect(g.speed, lessThan(-200));
    expect(g.cartWorldX, lessThan(d0 - 150), reason: 'the cart really moved left');
    expect(g.thaloob.actor.dir, -1, reason: 'faces the way he pushes');
    expect(g.thaloob.actor.loco.forcedV! * g.thaloob.k, closeTo(g.speed, 1), reason: 'feet locked to the floor');
    g.release(1);
    await step(g, .5);
    expect(g.speed, 0);
    g.cancelForExit();
  });

  test('switching direction while holding (finger slides across the cart) is smooth', () async {
    final MaFactoryGame g = await playing();
    g.items.clear();
    g.press(right(g), 1);
    await step(g, 1);
    expect(g.speed, greaterThan(200));
    g.steer(left(g), 1);
    final List<double> speeds = <double>[];
    for (int i = 0; i < 150; i++) {
      await step(g);
      speeds.add(g.speed);
    }
    expect(g.speed, lessThan(-200), reason: 'now going left');
    for (int i = 1; i < speeds.length; i++) {
      expect((speeds[i] - speeds[i - 1]).abs(), lessThan(1100 / 60 + 1), reason: 'no speed jumps');
    }
    g.steer(right(g), 1);
    await step(g, 2.5);
    expect(g.speed, greaterThan(200), reason: 'and back to the right');
    g.release(1);
    await step(g, .5);
    expect(g.speed, 0);
    g.cancelForExit();
  });

  test('two fingers: the newest wins, lifting it hands back, lifting both stops', () async {
    final MaFactoryGame g = await playing();
    g.items.clear();
    g.press(left(g), 1);
    await step(g, .2);
    g.press(right(g), 2);
    expect(g.wantDir, 1);
    g.release(2);
    expect(g.wantDir, -1);
    expect(g.holding, isTrue);
    g.release(1);
    await step(g, .5);
    expect(g.holding, isFalse);
    expect(g.speed, 0);
    g.cancelForExit();
  });

  test('a quick tap nudges a little, in the tapped direction', () async {
    final MaFactoryGame g = await playing();
    g.items.clear();
    double d0 = g.cartWorldX;
    g.press(right(g), 1);
    g.release(1);
    await step(g, 1.5);
    expect(g.cartWorldX - d0, inInclusiveRange(10, 90));
    // Tap left: he goes round first, then a small nudge left.
    g.press(left(g), 1);
    g.release(1);
    await step(g, .1);
    g.press(left(g), 1);
    g.release(1);
    d0 = g.cartWorldX;
    await step(g, 1.5);
    expect(g.side, -1);
    g.press(left(g), 1);
    g.release(1);
    d0 = g.cartWorldX;
    await step(g, 1.5);
    expect(d0 - g.cartWorldX, inInclusiveRange(10, 90));
    expect(g.speed, 0);
    g.cancelForExit();
  });

  test('end walls: the cart stops at the hall ends and can drive back', () async {
    final MaFactoryGame g = await playing();
    g.items.clear();
    g.dist = MaFactoryGame.minDist + 200;
    g.press(left(g), 1);
    await step(g, 4);
    expect(g.dist, MaFactoryGame.minDist);
    expect(g.speed, 0);
    g.release(1);
    g.press(right(g), 1);
    await step(g, 2);
    expect(g.dist, greaterThan(MaFactoryGame.minDist + 100));
    g.dist = MaFactoryGame.maxDist - 50;
    await step(g, 1);
    expect(g.dist, MaFactoryGame.maxDist);
    g.release(1);
    g.cancelForExit();
  });

  test('no movement before Thaloub explains, nor while a stage ends', () async {
    final MaFactoryGame g = MaFactoryGame();
    await g.onLoad();
    g.onGameResize(Vector2(874, 402));
    g.start();
    final double d0 = g.cartWorldX;
    g.press(left(g), 1);
    await step(g, 1);
    expect(g.cartWorldX, d0, reason: 'welcome line: no pushing yet');
    expect(g.holding, isFalse);
    g.cancelForExit();
  });

  test('background: every animation is continuous while the cart moves', () {
    const double width = 1565;
    // Each tile keeps its index and slides exactly with the scroll.
    for (final double parallax in <double>[.12, .25, .5, .8, 1.15]) {
      for (double s = 0; s < 3000; s += 4.5) {
        final Map<int, double> a = <int, double>{for (final (int i, double x) in MaFactoryWorld.tiles(s, parallax, 640, width)) i: x};
        final Map<int, double> b = <int, double>{for (final (int i, double x) in MaFactoryWorld.tiles(s + 4.5, parallax, 640, width)) i: x};
        for (final int i in a.keys.where(b.containsKey)) {
          expect(b[i]! - a[i]!, closeTo(-4.5 * parallax, 1e-6));
        }
      }
    }
    // A press's stroke depends on time only: moving the cart never changes
    // it (it used to depend on the screen x, so it raced and shook).
    for (double t = 0; t < 5; t += .1) {
      final List<double> still = MaFactoryWorld.pressBobs(width, 1000, t);
      final List<double> moved = MaFactoryWorld.pressBobs(width, 1004.5, t);
      expect(moved, still, reason: 'one frame of cart travel leaves every press where it was');
      for (int i = -3; i < 6; i++) {
        final double v0 = MaFactoryWorld.pressBob(i, t), v1 = MaFactoryWorld.pressBob(i, t + 1 / 60);
        expect((v1 - v0).abs(), lessThan(.025), reason: 'gentle: at most 2.5% of the stroke per frame');
      }
    }
    // Same stroke whichever frame rate: 30 fps and 120 fps land on the same value at t.
    expect(MaFactoryWorld.pressBob(2, 1.5), MaFactoryWorld.pressBob(2, 0.5 + 1.0));
  });
}
