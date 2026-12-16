import 'dart:async';
import 'dart:io';

import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/core/audio/sfx_bank.dart';
import 'package:osratouna_fatha/engines/common/voice_line_director.dart';
import 'package:osratouna_fatha/engines/ma_common/ma_sfx.dart';
import 'package:osratouna_fatha/engines/ma_factory/ma_factory_game.dart';
import 'package:osratouna_fatha/engines/ma_intro/ma_intro_game.dart';

/// Letter مَ sound effects: files and licences on disk, the bank's mixing
/// rules, and that each story/gameplay moment sounds on the right frame.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<(String, String, double)> io;
  setUp(() {
    io = <(String, String, double)>[];
    AudioManager.instance.resetSessionForTest();
    SfxBank.debugHook = (String e, String p, double v) => io.add((e, p.split('/').last, v));
  });
  tearDown(() {
    SfxBank.debugHook = null;
    VoiceLineDirector.debugPlay = null;
    AudioManager.instance.resetSessionForTest();
    AudioManager.instance.setEnabled(true);
  });

  group('assets', () {
    test('every effect is bundled, declared, credited and CC0', () {
      final String pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec, contains('- assets/audio/ma_sfx/'));
      final String credits = File('assets/audio/ma_sfx/CREDITS.md').readAsStringSync();
      for (final MaSfx s in MaSfx.values) {
        final File f = File(s.path);
        expect(f.existsSync(), isTrue, reason: s.path);
        expect(f.lengthSync(), greaterThan(2000), reason: s.path);
        final String row = credits.split('\n').firstWhere((String l) => l.startsWith('| `${s.file}.m4a`'), orElse: () => '');
        expect(row, contains('CC0 1.0'), reason: '${s.file} credited');
        expect(row, contains('https://freesound.org/people/'), reason: '${s.file} source page');
        expect(row, contains(s.loop ? '| loop |' : '| one-shot |'), reason: '${s.file} type');
        expect(s.volume, lessThan(1), reason: 'effects sit under the voice');
      }
      // No runtime downloads: every path is a bundled asset.
      expect(MaSfx.values.every((MaSfx s) => s.path.startsWith('assets/')), isTrue);
    });
  });

  group('SfxBank', () {
    test('loops fade in, duck, retarget and release; one-shots dedupe by gap', () {
      final SfxBank b = SfxBank();
      b.loop('room', 'assets/audio/ma_sfx/ma_amb_hum.m4a', volume: .5, fade: .5);
      b.update(.02);
      expect(b.levelOf('room'), greaterThan(0));
      expect(b.levelOf('room'), lessThan(.1), reason: 'fades in, no jump');
      for (int i = 0; i < 60; i++) {
        b.update(1 / 60);
      }
      expect(b.levelOf('room'), closeTo(.5, .01));
      b.duck = .4;
      for (int i = 0; i < 60; i++) {
        b.update(1 / 60);
      }
      final double applied = io.lastWhere(((String, String, double) e) => e.$2 == 'ma_amb_hum.m4a').$3;
      expect(applied, closeTo(.2, .02), reason: 'ducked under speech');
      b.stopLoop('room', fade: .3);
      for (int i = 0; i < 40; i++) {
        b.update(1 / 60);
      }
      expect(b.playing('room'), isFalse);
      b.shot('assets/audio/ma_sfx/ma_item_drop.m4a', volume: .3, gap: .5);
      b.shot('assets/audio/ma_sfx/ma_item_drop.m4a', volume: .3, gap: .5);
      expect(b.log.where((String l) => l == 'shot:ma_item_drop').length, 1);
      b.later(.25, 'assets/audio/ma_sfx/ma_counter_fill.m4a');
      b.update(.1);
      expect(b.log.contains('shot:ma_counter_fill'), isFalse, reason: 'waits on the game clock');
      b.update(.2);
      expect(b.log.contains('shot:ma_counter_fill'), isTrue);
      b.dispose();
      b.shot('assets/audio/ma_sfx/ma_knock_metal.m4a');
      expect(b.log.contains('shot:ma_knock_metal'), isFalse, reason: 'nothing after dispose');
    });

    test('muted app: no effects, loops stay silent', () {
      AudioManager.instance.setEnabled(false);
      final SfxBank b = SfxBank();
      b.shot('assets/audio/ma_sfx/ma_knock_metal.m4a');
      b.loop('room', 'assets/audio/ma_sfx/ma_amb_hum.m4a', volume: .5);
      for (int i = 0; i < 60; i++) {
        b.update(1 / 60);
      }
      expect(io, isEmpty);
      b.dispose();
    });
  });

  test('runner music volume is per start (factory mix never leaks into the runner)', () async {
    AudioManager.instance.debugRunnerPlayHook = (String p, String c) async {};
    await AudioManager.instance.startRunnerMusic(volume: .45);
    expect(AudioManager.instance.runnerMusicVolume, .45);
    AudioManager.instance.setRunnerMusicVolume(.22);
    expect(AudioManager.instance.runnerMusicVolume, .22);
    AudioManager.instance.stopRunnerAudio();
    await AudioManager.instance.startRunnerMusic();
    expect(AudioManager.instance.runnerMusicVolume, 1);
  });

  test('intro: every beat sounds on its own frame, beds follow the machine', () async {
    double clock = 0;
    final List<(double, Completer<void>)> pending = <(double, Completer<void>)>[];
    VoiceLineDirector.debugPlay = (VoiceLine v) {
      final Completer<void> c = Completer<void>();
      pending.add((clock + v.duration.inMilliseconds / 1000, c));
      return c.future;
    };
    final MaIntroGame g = MaIntroGame();
    await g.onLoad();
    g.onGameResize(Vector2(874, 402));
    g.start();
    // One timeline of story beats and sounds, in frame order.
    final List<String> tl = <String>[];
    int seenBeats = 0, seenSfx = 0;
    bool snoreWhileAsleep = false, gearsAfterButton = false;
    while (clock < 90 && g.phase != MaIntroPhase.done) {
      g.update(1 / 60);
      clock += 1 / 60;
      for (; seenBeats < g.beats.length; seenBeats++) {
        tl.add('beat:${g.beats[seenBeats]}');
      }
      for (; seenSfx < g.sound.bank.log.length; seenSfx++) {
        tl.add(g.sound.bank.log[seenSfx]);
      }
      if (g.machine.awake < .5 && g.phase == MaIntroPhase.discover) {
        snoreWhileAsleep = g.sound.bank.playing('snore');
      }
      if (g.machine.lights > .5 && g.fade <= 0) {
        gearsAfterButton = gearsAfterButton || g.sound.bank.playing('ambGears');
      }
      for (final (double, Completer<void>) p in List<(double, Completer<void>)>.of(pending)) {
        if (clock >= p.$1) {
          pending.remove(p);
          p.$2.complete();
        }
      }
      await Future<void>.delayed(Duration.zero);
    }
    expect(g.phase, MaIntroPhase.done);
    final List<String> shots = tl.where((String s) => s.startsWith('shot:')).map((String s) => s.substring(5)).toList();
    int at(String s, [int from = 0]) => shots.indexOf(s, from);
    expect(shots.where((String s) => s == 'ma_tiptoe_tap').length, greaterThan(4), reason: 'footsteps on plants');
    expect(shots.where((String s) => s == 'ma_knock_metal').length, 3);
    expect(shots.where((String s) => s == 'ma_lever_pull').length, 3);
    expect(shots.where((String s) => s == 'ma_press_stamp').length, 3);
    // Story order.
    final List<String> order = <String>[
      'ma_knock_metal', 'ma_machine_wake', 'ma_button_click', 'ma_crate_slide', 'ma_crate_open', 'ma_letter_rise', //
      'ma_fatha_whoosh', 'ma_fatha_land', 'ma_lever_pull', 'ma_press_stamp', 'ma_gear_gate',
    ];
    int last = -1;
    for (final String s in order) {
      final int i = at(s, last + 1);
      expect(i, greaterThan(last), reason: '$s after the previous beat');
      last = i;
    }
    // Same frame as the picture: each beat is immediately followed by its sound.
    void sameFrame(String beat, String sfx) {
      final int b = tl.indexOf('beat:$beat');
      expect(b, greaterThanOrEqualTo(0), reason: beat);
      expect(tl.sublist(b, (b + 4).clamp(0, tl.length)), contains('shot:$sfx'), reason: '$beat → $sfx');
    }

    sameFrame('awake', 'ma_machine_wake');
    sameFrame('letterRises', 'ma_letter_rise');
    sameFrame('fathaLands', 'ma_fatha_land');
    sameFrame('stamp0', 'ma_press_stamp');
    sameFrame('stamp1', 'ma_press_stamp');
    sameFrame('stamp2', 'ma_press_stamp');
    // Letters only (Dec 2026): no banana in the intro, so no cork pop or catch.
    expect(shots, isNot(contains('ma_catch_banana')));
    sameFrame('finale', 'ma_gear_gate');
    expect(snoreWhileAsleep, isTrue, reason: 'snores while asleep');
    expect(tl, contains('stop:snore'), reason: 'snore stops when it wakes');
    expect(gearsAfterButton, isTrue);
    expect(tl.indexOf('loop:ambGears'), greaterThan(tl.indexOf('shot:ma_button_click')));
    // Fades out with the picture; leaving releases everything.
    expect(g.sound.bank.playing('ambRoom'), isFalse);
    g.cancelForExit();
    expect(g.sound.bank.closed, isTrue);
    expect(io.last.$1, 'dispose');
  });

  test('factory: gameplay effects, cart wheels follow speed, music mixed under voice, cleanup', () async {
    AudioManager.instance.debugRunnerPlayHook = (String p, String c) async {};
    double clock = 0;
    final List<(double, Completer<void>)> pending = <(double, Completer<void>)>[];
    VoiceLineDirector.debugPlay = (VoiceLine v) {
      final Completer<void> c = Completer<void>();
      pending.add((clock + v.duration.inMilliseconds / 1000, c));
      return c.future;
    };
    final MaFactoryGame g = MaFactoryGame()..autoPush = true;
    await g.onLoad();
    g.onGameResize(Vector2(874, 402));
    g.start();
    expect(AudioManager.instance.runnerMusicVolume, closeTo(.45, .001));
    double maxCart = 0, cartAtRest = 1;
    bool restSeen = false;
    while (clock < 240 && g.phase != MaFactoryPhase.done) {
      g.update(1 / 60);
      clock += 1 / 60;
      final double c = g.sound.bank.levelOf('cartRoll');
      if (g.speed > 250) {
        maxCart = c > maxCart ? c : maxCart;
      }
      if (g.phase == MaFactoryPhase.play && g.speed == 0 && clock > 30) {
        restSeen = true;
        cartAtRest = c < cartAtRest ? c : cartAtRest;
      }
      for (final (double, Completer<void>) p in List<(double, Completer<void>)>.of(pending)) {
        if (clock >= p.$1) {
          pending.remove(p);
          p.$2.complete();
        }
      }
      await Future<void>.delayed(Duration.zero);
    }
    expect(g.phase, MaFactoryPhase.done);
    final List<String> log = g.sound.bank.log;
    int n(String s) => log.where((String l) => l == 'shot:$s').length;
    expect(log.take(5), containsAll(<String>['loop:ambRoom', 'loop:ambGears', 'loop:ambConveyor', 'loop:ambHum']));
    // VOCAB-01: one مَ hall, no fruit.
    expect(n('ma_catch_cube'), 3);
    expect(n('ma_catch_banana'), 0);
    expect(n('ma_counter_fill'), 3);
    expect(n('ma_wrong_cube'), g.wrongCatches);
    expect(n('ma_wrong_cube'), greaterThanOrEqualTo(1), reason: 'a رَ / سَ cube bounced out');
    expect(n('ma_wrong_fruit'), 0);
    expect(n('ma_item_drop'), g.cueLog.where((MaFactoryCue c) => c == MaFactoryCue.itemDrop).length);
    expect(n('ma_target_appear'), greaterThanOrEqualTo(6));
    expect(n('ma_gear_gate'), 0, reason: 'no gate to a second hall');
    expect(n('ma_room_whoosh'), 0);
    expect(n('ma_celebrate_fanfare'), 2, reason: 'the hall completion + finale');
    expect(n('ma_cork_pop'), 1);
    expect(n('ma_confetti_horn'), 1);
    expect(log.last, 'stop:cartRoll', reason: 'all beds fade at the end');
    expect(maxCart, greaterThan(.2), reason: 'wheels audible at speed');
    expect(restSeen, isTrue);
    expect(cartAtRest, lessThan(.02), reason: 'wheels silent at rest');
    expect(g.cueLog, isNot(contains(MaFactoryCue.gate)));
    expect(g.cueLog, isNot(contains(MaFactoryCue.roomChange)));
    g.cancelForExit();
    expect(g.sound.bank.closed, isTrue);
  });
}
