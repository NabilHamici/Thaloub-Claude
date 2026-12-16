import 'dart:async';

import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/engines/common/voice_line_director.dart';
import 'package:osratouna_fatha/engines/ma_common/ma_voice.dart';
import 'package:osratouna_fatha/engines/ma_factory/ma_factory_game.dart';
import 'package:osratouna_fatha/engines/ma_factory/ma_factory_world.dart';

/// Letter مَ factory: the rules a child relies on.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late double clock;
  late List<(double, Completer<void>)> pending;
  late int inFlight, maxInFlight;

  setUp(() {
    clock = 0;
    pending = <(double, Completer<void>)>[];
    inFlight = 0;
    maxInFlight = 0;
    AudioManager.instance.resetSessionForTest();
    AudioManager.instance.debugRunnerPlayHook = (String p, String c) async {};
    VoiceLineDirector.debugPlay = (VoiceLine v) {
      inFlight++;
      maxInFlight = inFlight > maxInFlight ? inFlight : maxInFlight;
      final Completer<void> c = Completer<void>();
      pending.add((clock + v.duration.inMilliseconds / 1000, c));
      return c.future.whenComplete(() => inFlight--);
    };
  });
  tearDown(() {
    VoiceLineDirector.debugPlay = null;
    AudioManager.instance.resetSessionForTest();
  });

  Future<void> step(MaFactoryGame g) async {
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

  Future<void> until(MaFactoryGame g, bool Function() f, {double max = 60}) async {
    double el = 0;
    while (!f() && el < max) {
      await step(g);
      el += 1 / 60;
    }
  }

  Future<MaFactoryGame> newGame({void Function()? onComplete}) async {
    final MaFactoryGame g = MaFactoryGame(onComplete: onComplete);
    await g.onLoad();
    g.onGameResize(Vector2(874, 402));
    g.start();
    return g;
  }

  /// Drops an item straight over the cart, about to land in it.
  MaItem dropOnCart(MaFactoryGame g, MaItemKind k) {
    final MaItem i = MaItem(k, g.dist + g.cartX, 999)..y = MaFactoryGame.rimY - 40;
    g.items.add(i);
    return i;
  }

  test('no pushing before Thaloub has explained; then hold pushes, release stops', () async {
    final MaFactoryGame g = await newGame();
    g.press();
    await until(g, () => false, max: .5);
    expect(g.speed, 0, reason: 'welcome: not yet');
    await until(g, () => g.voice.spoke(MaFactoryVoice.findCubes));
    g.press();
    await until(g, () => false, max: 1.2);
    expect(g.speed, greaterThan(200));
    expect(g.thaloob.performance, 'maPush');
    expect(g.thaloob.actor.loco.forcedV! * g.thaloob.k, closeTo(g.speed, 1), reason: 'his feet move with the floor');
    g.release();
    await until(g, () => false, max: .8);
    expect(g.speed, 0);
    // A quick tap still nudges the cart a little.
    final double d0 = g.dist;
    g.press();
    g.release();
    await until(g, () => false, max: .8);
    expect(g.dist - d0, greaterThan(10));
  });

  test('a مَ cube in the cart counts once; wrong cubes bounce out with no penalty', () async {
    final MaFactoryGame g = await newGame();
    await until(g, () => g.phase == MaFactoryPhase.play);
    g.items.clear();
    dropOnCart(g, MaItemKind.raCube);
    await until(g, () => false, max: .6);
    expect(g.found, 0);
    expect(g.wrongCatches, 1);
    expect(g.cargo, isEmpty);
    expect(g.cueLog, contains(MaFactoryCue.catchWrong));
    expect(g.phase, MaFactoryPhase.play, reason: 'no failure state');
    dropOnCart(g, MaItemKind.maCube);
    await until(g, () => g.found == 1, max: 1);
    expect(g.found, 1);
    expect(g.cargo, <MaItemKind>[MaItemKind.maCube]);
    // The catch line waits for the "not مَ" line to finish (no overlap).
    await until(g, () => g.voice.log.contains(MaFactoryVoice.catchCube1), max: 3);
    expect(g.voice.log, contains(MaFactoryVoice.catchCube1));
    expect(maxInFlight, 1);
    // Already in the cart: never counted again.
    await until(g, () => false, max: 2);
    expect(g.found, 1);
  });

  test('wrong-catch voice is gentle and rare (not on every wrong catch)', () async {
    final MaFactoryGame g = await newGame();
    await until(g, () => g.phase == MaFactoryPhase.play);
    await until(g, () => g.voice.idle);
    for (int k = 0; k < 3; k++) {
      g.items.clear();
      dropOnCart(g, MaItemKind.saCube);
      await until(g, () => false, max: .7);
    }
    expect(g.wrongCatches, 3);
    expect(g.voice.log.where((MaFactoryVoice v) => v == MaFactoryVoice.wrongCube).length, 1);
    // PDF p8: a hint after two practice errors (queued, never overlapping).
    await until(g, () => g.voice.log.contains(MaFactoryVoice.hintCube), max: 6);
    expect(g.voice.log.where((MaFactoryVoice v) => v == MaFactoryVoice.hintCube).length, 1);
    expect(maxInFlight, 1);
  });

  test('idle hint after 5 s (PDF p8: 4–6 s without action)', () async {
    expect(MaFactoryGame.hintAfter, inInclusiveRange(4, 6));
    expect(MaFactoryGame.hintAfterWrong, 2);
  });

  test('items keep coming even if the child never pushes; a hint follows', () async {
    final MaFactoryGame g = await newGame();
    await until(g, () => g.phase == MaFactoryPhase.play);
    final int before = g.cueLog.where((MaFactoryCue c) => c == MaFactoryCue.itemDrop).length;
    await until(g, () => false, max: 20);
    expect(g.cueLog.where((MaFactoryCue c) => c == MaFactoryCue.itemDrop).length, greaterThan(before + 4));
    expect(g.voice.log, contains(MaFactoryVoice.hintCube));
    for (final MaItem i in g.items) {
      expect(g.screenX(i), lessThan(g.worldWidth), reason: 'drops are on screen');
    }
  });

  test('VOCAB-01: one مَ hall, then "say مَ" and the finale; no gate, no fruit hall; completes once', () async {
    int done = 0;
    final MaFactoryGame g = await newGame(onComplete: () => done++);
    expect(g.stages.length, 1);
    final Set<MaItemKind> seen = <MaItemKind>{};
    g.autoPush = true;
    while (g.phase != MaFactoryPhase.done && clock < 240) {
      await step(g);
      seen.addAll(g.items.map((MaItem i) => i.kind));
      expect(g.phase, isNot(MaFactoryPhase.toNext), reason: 'no gear gate to a second hall');
    }
    expect(g.phase, MaFactoryPhase.done);
    expect(g.stage, 0);
    expect(g.cueLog.where((MaFactoryCue c) => c == MaFactoryCue.stageDone).length, 1);
    expect(g.cueLog, isNot(contains(MaFactoryCue.gate)));
    // Only مَ cubes and the introduced رَ / سَ cubes ever fall (p3, p25).
    expect(seen.difference(<MaItemKind>{MaItemKind.maCube, MaItemKind.raCube, MaItemKind.saCube}), isEmpty);
    final List<MaFactoryVoice> once = g.voice.log.where((MaFactoryVoice v) => v.once).toList();
    expect(once, <MaFactoryVoice>[
      MaFactoryVoice.welcome,
      MaFactoryVoice.findCubes,
      MaFactoryVoice.howToPush,
      MaFactoryVoice.catchCube1,
      MaFactoryVoice.catchCube2,
      MaFactoryVoice.catchCube3,
      MaFactoryVoice.sayMa,
      MaFactoryVoice.goodbye,
    ]);
    for (final MaFactoryVoice v in <MaFactoryVoice>[MaFactoryVoice.stage1Done, MaFactoryVoice.toNextRoom, MaFactoryVoice.findBananas, MaFactoryVoice.catchBanana1, MaFactoryVoice.catchBanana2, MaFactoryVoice.catchBanana3, MaFactoryVoice.wrongFruit, MaFactoryVoice.hintBanana, MaFactoryVoice.sayIt]) {
      expect(g.voice.log, isNot(contains(v)), reason: '${v.file} is not played');
    }
    // "Say it" models the letter with the approved مَ recording.
    expect(MaFactoryVoice.sayMa.path, 'assets/GamePlay4/MaIntro04_Ma_1.m4a');
    expect(maxInFlight, 1);
    await Future<void>.delayed(const Duration(milliseconds: 800));
    expect(done, 1);
  });

  test('layout fits narrow and wide screens', () async {
    for (final Vector2 c in <Vector2>[Vector2(874, 402), Vector2(1280, 720), Vector2(1024, 768)]) {
      final MaFactoryGame g = MaFactoryGame();
      await g.onLoad();
      g.onGameResize(c);
      g.start();
      expect(g.thaloubX, greaterThan(g.safeWorld.left + 80), reason: '$c');
      expect(g.cartX + 300, lessThan(g.worldWidth - 90), reason: 'room ahead for drops');
      expect(MaFactoryWorld.floor, lessThan(g.worldHeight));
      g.cancelForExit();
    }
  });
}
