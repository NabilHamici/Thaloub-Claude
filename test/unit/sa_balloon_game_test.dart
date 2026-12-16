import 'dart:async';
import 'dart:io';

import 'package:flame/components.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/analytics/learning_events.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/data/content_pack/content_pack.dart';
import 'package:osratouna_fatha/engines/paint/paint_voice.dart' show PaintLetter;
import 'package:osratouna_fatha/engines/sa_balloons/sa_balloon_game.dart';
import 'package:osratouna_fatha/engines/sa_balloons/sa_balloon_voice.dart';
import 'package:osratouna_fatha/engines/sa_balloons/sa_balloons.dart';

import '../support/test_packs.dart';

/// Letter س balloon game: voice integration, gating and the child's rules.
///
/// Voice clips "play" for their measured length in game time (the hook
/// completes them as the game clock passes), so ordering, waiting and
/// overlap are tested against the real recordings' lengths.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late double clock;
  late List<(double, Completer<void>)> pending;
  late List<String> played;
  late int inFlight, maxInFlight;

  setUp(() {
    clock = 0;
    pending = <(double, Completer<void>)>[];
    played = <String>[];
    inFlight = 0;
    maxInFlight = 0;
    AudioManager.instance.resetSessionForTest();
    AudioManager.instance.debugVoicePlayHook = (String path) {
      played.add(path);
      inFlight++;
      maxInFlight = inFlight > maxInFlight ? inFlight : maxInFlight;
      final SaVoice v = SaVoice.values.firstWhere((SaVoice v) => v.path == path);
      final Completer<void> c = Completer<void>();
      pending.add((clock + v.ms / 1000, c));
      return c.future.whenComplete(() => inFlight--);
    };
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers.global'), (MethodCall call) async => null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers'), (MethodCall call) async => 1);
  });

  tearDown(() => AudioManager.instance.resetSessionForTest());

  Future<void> step(SaBalloonGame g, [double dt = 1 / 60]) async {
    g.update(dt);
    clock += dt;
    for (final (double, Completer<void>) p in List<(double, Completer<void>)>.of(pending)) {
      if (clock >= p.$1) {
        pending.remove(p);
        p.$2.complete();
      }
    }
    await Future<void>.delayed(Duration.zero);
  }

  Future<double> runUntil(SaBalloonGame g, bool Function() done, {double max = 40}) async {
    double el = 0;
    while (!done() && el < max) {
      await step(g);
      el += 1 / 60;
    }
    return el;
  }

  Future<SaBalloonGame> newGame({void Function()? onComplete, LearningEventSink? events, ContentPack? pack}) async {
    final SaBalloonGame g = SaBalloonGame(onComplete: onComplete, events: events, pack: pack);
    await g.onLoad();
    g.onGameResize(Vector2(874, 402));
    g.start();
    return g;
  }

  Future<void> popCoversOf(SaBalloonGame g, int ti) async {
    while (g.balloons.any((Balloon b) => b.coverOf == ti)) {
      final List<Balloon> c = g.balloons.where((Balloon b) => b.coverOf == ti).toList()
        ..sort((Balloon a, Balloon b) => b.z.compareTo(a.z));
      g.tapAt(c.first.pos);
      await step(g);
    }
  }

  test('all 18 recordings exist, are declared, and map one-to-one', () {
    final String pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('- assets/GamePlay3/'));
    expect(SaVoice.values.length, 18);
    expect(SaVoice.values.map((SaVoice v) => v.file).toSet().length, 18);
    for (final SaVoice v in SaVoice.values) {
      expect(File(v.path).existsSync(), isTrue, reason: v.path);
      expect(v.file, startsWith('SaBalloon${(v.index + 1).toString().padLeft(2, '0')}_'), reason: 'gameplay order');
    }
    expect(SaVoice.values.where((SaVoice v) => !v.once).toSet(), <SaVoice>{SaVoice.hintSeen1, SaVoice.hintSeen2, SaVoice.hintSamaka});
  });

  test('entrance voice plays while he flies, his jaw moving', () async {
    final SaBalloonGame g = await newGame();
    await step(g);
    expect(played, <String>[SaVoice.entrance.path]);
    expect(g.phase, BalloonPhase.flyIn);
    await runUntil(g, () => clock > 1);
    expect(g.thaloob.actor.speaking, isTrue);
    expect(g.thaloob.performance, 'balloonFly');
    await runUntil(g, () => g.spoke(SaVoice.entrance));
    expect(g.phase, BalloonPhase.flyIn, reason: 'the line fits inside the flight');
    await step(g);
    expect(g.thaloob.actor.speaking, isFalse);
  });

  test('intro: names سَ while pointing; swarm waits for the line; taps open during the explanation', () async {
    final SaBalloonGame g = await newGame();
    await runUntil(g, () => g.voiceNow == SaVoice.findSeen);
    expect(g.thaloob.performance, 'balloonPoint');
    expect(g.balloons, isEmpty);
    await runUntil(g, () => g.balloons.isNotEmpty);
    expect(g.spoke(SaVoice.findSeen), isTrue, reason: 'swarm only after he finished naming it');
    expect(g.voiceNow, SaVoice.popForSeen);
    await runUntil(g, () => g.phase == BalloonPhase.play);
    expect(g.voiceNow, SaVoice.popForSeen, reason: 'child may start while he explains');
  });

  test('uncovered سَ is not collected until the child taps it; catches play 04, 05, 06 in order', () async {
    final SaBalloonGame g = await newGame();
    await runUntil(g, () => g.phase == BalloonPhase.play);
    for (int i = 0; i < 3; i++) {
      await popCoversOf(g, i);
      expect(g.targets[i].revealed, isTrue);
      // Waits for the child.
      await runUntil(g, () => false, max: 4);
      expect(g.targets[i].caught, isFalse);
      expect(g.phase, BalloonPhase.play);
      final int before = played.where((String p) => p.contains('Catch')).length;
      // Rapid double tap: one catch, one voice.
      g.tapAt(g.targets[i].pos);
      g.tapAt(g.targets[i].pos);
      expect(g.targets[i].caught, isTrue);
      await runUntil(g, () => g.phase != BalloonPhase.catching, max: 3);
      expect(played.where((String p) => p.contains('Catch')).length, before + 1);
      await runUntil(g, () => g.voiceIdle, max: 4);
    }
    expect(played.where((String p) => p.contains('Catch')).toList(), <String>[
      SaVoice.catchSeen1.path,
      SaVoice.catchSeen2.path,
      SaVoice.catchSeen3.path,
    ]);
    expect(maxInFlight, 1);
  });

  test('wrong pops: no voice, Thaloub reacts and after a few points the way', () async {
    final SaBalloonGame g = await newGame();
    await runUntil(g, () => g.phase == BalloonPhase.play);
    await runUntil(g, () => g.voiceIdle);
    final int voices = played.length;
    for (int i = 0; i < 4; i++) {
      // A balloon nowhere near a hidden letter.
      final Balloon free = g.balloons.lastWhere((Balloon b) =>
          !b.isCover && g.playRect.contains(b.pos) && g.targets.every((BalloonTarget t) => (t.pos - b.pos).distance > 170));
      g.tapAt(free.pos);
      await step(g);
    }
    expect(played.length, voices, reason: 'no success or failure voice for wrong pops');
    expect(g.thaloob.performance, 'balloonPoint');
    expect(g.phase, BalloonPhase.play, reason: 'no failure state');
  });

  test('hints: only after 5 quiet seconds (PDF p8: 4–6 s), alternate 07/08, never over another line', () async {
    expect(SaBalloonGame.hintAfter, inInclusiveRange(4, 6));
    final SaBalloonGame g = await newGame();
    await runUntil(g, () => g.phase == BalloonPhase.play);
    await runUntil(g, () => g.voiceIdle);
    final double first = await runUntil(g, () => g.voiceNow == SaVoice.hintSeen1, max: 10);
    expect(first, closeTo(SaBalloonGame.hintAfter, .1));
    expect(g.thaloob.performance, 'balloonPoint');
    await runUntil(g, () => g.voiceNow == SaVoice.hintSeen2, max: 12);
    await runUntil(g, () => g.voiceNow == SaVoice.hintSeen1, max: 12);
    final List<String> hints = played.where((String p) => p.contains('Hint')).toList();
    expect(hints, <String>[SaVoice.hintSeen1.path, SaVoice.hintSeen2.path, SaVoice.hintSeen1.path]);
    expect(maxInFlight, 1);
  });

  test('VOCAB-01: one سَ round, no سمكة card, no word lines, no flight to a second roof', () async {
    final SaBalloonGame g = await newGame();
    expect(g.rounds, <(TargetKind, int)>[(TargetKind.seen, 3)]);
    g.autoTaps = true;
    await runUntil(g, () => g.phase == BalloonPhase.done, max: 150);
    for (final SaVoice v in <SaVoice>[SaVoice.wordIntro, SaVoice.popForSamaka, SaVoice.hintSamaka, SaVoice.catchSamaka, SaVoice.round2Complete, SaVoice.sayItSamaka, SaVoice.transition]) {
      expect(played, isNot(contains(v.path)), reason: '${v.file} is not played');
    }
    expect(g.targets.where((BalloonTarget t) => t.kind == TargetKind.samaka), isEmpty);
  });

  test('shipped step 4 shows سَ only: no decoy letter ever appears (client decision)', () async {
    final SaBalloonGame g = await newGame();
    g.autoTaps = true;
    await runUntil(g, () => g.phase == BalloonPhase.done, max: 150);
    expect(g.targets.where((BalloonTarget t) => t.isDecoy), isEmpty);
    expect(g.decoys.expand((List<PaintLetter> d) => d), isEmpty);
  });

  test('engine: decoy tokens (test pack) hide under balloons; tapping one is a wrong attempt with a funny, non-rewarding reaction', () async {
    final _Sink sink = _Sink();
    final SaBalloonGame g = await newGame(events: sink, pack: balloonDecoyTestPack());
    await runUntil(g, () => g.phase == BalloonPhase.play);
    final List<BalloonTarget> decoys = g.targets.where((BalloonTarget t) => t.isDecoy).toList();
    expect(decoys.map((BalloonTarget t) => t.decoy), <PaintLetter>[PaintLetter.ra, PaintLetter.ra]);
    expect(g.targets.take(3).every((BalloonTarget t) => !t.isDecoy), isTrue);
    // Uncovering a decoy is quiet: no "found it" cue.
    final int ti = g.targets.indexOf(decoys.first);
    final int cues = g.cueLog.where((SaBalloonCue c) => c == SaBalloonCue.targetRevealed).length;
    await popCoversOf(g, ti);
    expect(decoys.first.revealed, isTrue);
    expect(g.cueLog.where((SaBalloonCue c) => c == SaBalloonCue.targetRevealed).length, cues);
    final int voices = played.length;
    g.tapAt(decoys.first.pos);
    await step(g);
    expect(decoys.first.dismissed, isTrue, reason: 'it wobbles and floats away');
    expect(g.found, 0, reason: 'a decoy is never collected');
    expect(g.phase, BalloonPhase.play, reason: 'no right/wrong screen');
    expect(played.length, voices, reason: 'no "wrong" voice');
    expect(sink.attempts.last, ('sa_balloons.r0.t0', 'ra', false));
    expect(sink.events.last.$1, 'distractor_hit');
    // A dismissed decoy cannot be tapped again.
    g.tapAt(decoys.first.pos);
    expect(sink.attempts.where(((String, String, bool) a) => !a.$3).length, 1);
  });

  test('engine: two decoy taps (test pack) bring the hint at once (PDF p8: after two practice errors)', () async {
    final _Sink sink = _Sink();
    final SaBalloonGame g = await newGame(events: sink, pack: balloonDecoyTestPack());
    await runUntil(g, () => g.phase == BalloonPhase.play);
    await runUntil(g, () => g.voiceIdle);
    for (final BalloonTarget d in g.targets.where((BalloonTarget t) => t.isDecoy).toList()) {
      await popCoversOf(g, g.targets.indexOf(d));
      g.tapAt(d.pos);
      await step(g);
    }
    expect(sink.hints, <(String, String)>[('sa_balloons.r0.t0', 'idle')]);
    await runUntil(g, () => g.voiceNow == SaVoice.hintSeen1, max: 2);
    expect(g.voiceNow, SaVoice.hintSeen1);
  });

  test('a catch during a hint waits for the hint to finish (no overlap, no cut-off)', () async {
    final SaBalloonGame g = await newGame();
    await runUntil(g, () => g.phase == BalloonPhase.play);
    await popCoversOf(g, 0);
    await runUntil(g, () => g.voiceNow == SaVoice.hintSeen1, max: 12);
    g.tapAt(g.targets[0].pos);
    expect(g.targets[0].caught, isTrue, reason: 'the catch itself is immediate');
    expect(g.voiceNow, SaVoice.hintSeen1);
    await runUntil(g, () => g.voiceNow == SaVoice.catchSeen1, max: 4);
    expect(g.spoke(SaVoice.hintSeen1), isTrue);
    expect(maxInFlight, 1);
  });

  test('full game: exact voice order, repeat-after-me pauses, completes once', () async {
    int done = 0;
    final SaBalloonGame g = await newGame(onComplete: () => done++);
    g.autoTaps = true;
    double sayPauseStart = -1;
    final List<double> pauses = <double>[];
    while (g.phase != BalloonPhase.done && clock < 150) {
      await step(g);
      if (g.phase == BalloonPhase.sayIt && g.thaloob.performance == 'earListen' && sayPauseStart < 0) {
        sayPauseStart = clock;
        expect(g.voiceIdle, isTrue, reason: 'the child speaks into silence');
      }
      if (sayPauseStart >= 0 && g.phase != BalloonPhase.sayIt) {
        pauses.add(clock - sayPauseStart);
        sayPauseStart = -1;
      }
    }
    expect(g.phase, BalloonPhase.done);
    final List<String> noHints = played.where((String p) => !p.contains('Hint')).toList();
    expect(noHints, <String>[
      for (final SaVoice v in <SaVoice>[SaVoice.entrance, SaVoice.findSeen, SaVoice.popForSeen, SaVoice.catchSeen1, SaVoice.catchSeen2, SaVoice.catchSeen3, SaVoice.round1Complete, SaVoice.sayItSeen, SaVoice.goodbye]) v.path,
    ]);
    expect(maxInFlight, 1);
    expect(pauses.length, 1);
    for (final double p in pauses) {
      expect(p, greaterThanOrEqualTo(SaBalloonGame.sayPause - .05));
    }
    // One roof: "say سَ", then the goodbye after the last find.
    expect(played, isNot(contains(SaVoice.transition.path)));
    expect(played.last, SaVoice.goodbye.path);
    await Future<void>.delayed(const Duration(milliseconds: 800));
    expect(done, 1);
  });

  test('repeat-after-me: a tap on the letter after a moment moves on', () async {
    final SaBalloonGame g = await newGame();
    g.autoTaps = true;
    await runUntil(g, () => g.phase == BalloonPhase.sayIt && g.thaloob.performance == 'earListen', max: 90);
    g.autoTaps = false;
    g.tapAt(g.stageCentre);
    await step(g);
    expect(g.phase, BalloonPhase.sayIt, reason: 'not before the child had a moment');
    await runUntil(g, () => false, max: 1.4);
    g.tapAt(g.stageCentre);
    await step(g);
    expect(g.phase, BalloonPhase.finale, reason: 'one roof: the finale follows');
  });

  test('leaving mid-line stops the voice and queues nothing more', () async {
    final SaBalloonGame g = await newGame();
    await runUntil(g, () => g.voiceNow == SaVoice.findSeen);
    g.cancelForExit();
    expect(g.voiceNow, isNull);
    final int n = played.length;
    await runUntil(g, () => false, max: 3);
    expect(played.length, n);
  });

  test('background music: the runner bed starts once, pauses with the app, stops on exit', () async {
    final List<String> runner = <String>[];
    AudioManager.instance.debugRunnerPlayHook = (String path, String channel) async => runner.add('$channel:$path');
    final SaBalloonGame g = await newGame();
    await runUntil(g, () => g.phase == BalloonPhase.play);
    expect(runner.where((String r) => r.startsWith('music:')).toList(), <String>['music:${RunnerAudio.backgroundMusic}']);
    expect(AudioManager.instance.runnerMusicStartCount, 1);
    g.lifecycleStateChange(AppLifecycleState.paused);
    expect(AudioManager.instance.runnerMusicPausedForTest, isTrue);
    g.lifecycleStateChange(AppLifecycleState.resumed);
    expect(AudioManager.instance.runnerMusicPausedForTest, isFalse);
    g.cancelForExit();
    expect(AudioManager.instance.runnerMusicActiveForTest, isFalse);
  });

  test('every popped balloon plays the pop sound once (rapid taps included); catches do not', () async {
    final List<String> runner = <String>[];
    AudioManager.instance.debugRunnerPlayHook = (String path, String channel) async => runner.add('$channel:$path');
    final SaBalloonGame g = await newGame();
    await runUntil(g, () => g.phase == BalloonPhase.play);
    // Rapid taps on several balloons in one frame.
    final List<Balloon> some = g.balloons.where((Balloon b) => !b.isCover).take(4).toList();
    for (final Balloon b in some) {
      g.tapAt(b.pos);
    }
    await popCoversOf(g, 0);
    final int pops = runner.where((String r) => r == 'pop:${BalloonAudio.pop}').length;
    expect(pops, g.pops);
    g.tapAt(g.targets[0].pos);
    expect(g.targets[0].caught, isTrue);
    expect(runner.where((String r) => r.startsWith('pop:')).length, pops, reason: 'catching is not a pop');
    expect(AudioManager.instance.balloonPopPlayCount, g.pops);
  });

  test('targets stay on screen and clear of Thaloub on narrow and wide stages', () async {
    for (final Vector2 c in <Vector2>[Vector2(874, 402), Vector2(1280, 720), Vector2(1024, 768)]) {
      final SaBalloonGame g = SaBalloonGame();
      await g.onLoad();
      g.onGameResize(c);
      g.start();
      await runUntil(g, () => g.phase == BalloonPhase.play);
      final Rect screen = Rect.fromLTWH(0, 0, g.worldWidth, g.worldHeight);
      for (final BalloonTarget t in g.targets) {
        expect(screen.deflate(50).contains(t.pos), isTrue, reason: '$c');
        expect(t.pos.dx, greaterThan(g.perchX + 150));
      }
      g.cancelForExit();
    }
  });
}

class _Sink implements LearningEventSink {
  final List<(String, String, bool)> attempts = <(String, String, bool)>[];
  final List<(String, String)> hints = <(String, String)>[];
  final List<(String, Map<String, Object?>)> events = <(String, Map<String, Object?>)>[];

  @override
  void prompt(String promptId, {String? item}) {}

  @override
  void attempt(String promptId, {required String choice, required bool correct}) => attempts.add((promptId, choice, correct));

  @override
  void hint(String promptId, {String kind = 'idle'}) => hints.add((promptId, kind));

  @override
  void event(String name, [Map<String, Object?> payload = const <String, Object?>{}]) => events.add((name, payload));
}
