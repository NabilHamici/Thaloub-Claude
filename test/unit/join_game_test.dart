import 'dart:async';
import 'dart:io';

import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/core/audio/sfx_bank.dart';
import 'package:osratouna_fatha/core/localization/path_strings.dart';
import 'package:osratouna_fatha/engines/common/voice_line_director.dart';
import 'package:osratouna_fatha/engines/join/join_art.dart';
import 'package:osratouna_fatha/engines/join/join_game.dart';
import 'package:osratouna_fatha/engines/join/join_sfx.dart';
import 'package:osratouna_fatha/engines/join/join_voice.dart';
import 'package:osratouna_fatha/engines/join/join_voice_mouth.dart';
import 'package:osratouna_fatha/engines/paint/paint_voice.dart';

/// Step 8 rules: سَ and مَ hold hands, رَ never holds the letter after it;
/// discovery, gentle snaps, simplifying, hints, listen-again, the bridge,
/// layout, audio files and cleanup.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late double clock;
  late List<(double, Completer<void>)> pending;
  late List<VoiceLine> said;
  late List<String> sfx;
  late int inFlight, maxInFlight;

  setUp(() {
    clock = 0;
    pending = <(double, Completer<void>)>[];
    said = <VoiceLine>[];
    sfx = <String>[];
    inFlight = 0;
    maxInFlight = 0;
    AudioManager.instance.resetSessionForTest();
    SfxBank.debugHook = (String e, String p, double v) {
      if (e == 'shot') {
        sfx.add(p.split('/').last.split('.').first);
      }
    };
    VoiceLineDirector.debugPlay = (VoiceLine v) {
      said.add(v);
      inFlight++;
      maxInFlight = inFlight > maxInFlight ? inFlight : maxInFlight;
      final Completer<void> c = Completer<void>();
      pending.add((clock + v.duration.inMilliseconds / 1000, c));
      return c.future.whenComplete(() => inFlight--);
    };
  });
  tearDown(() {
    VoiceLineDirector.debugPlay = null;
    SfxBank.debugHook = null;
    AudioManager.instance.resetSessionForTest();
  });

  Future<void> step(JoinGame g, [double secs = 1 / 60]) async {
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

  Future<void> until(JoinGame g, bool Function() f, {double max = 150}) async {
    double e = 0;
    while (!f() && e < max) {
      await step(g);
      e += 1 / 60;
    }
    expect(f(), isTrue, reason: 'timed out; beats ${g.beats}');
  }

  void drag(JoinGame g, int a, int b) {
    g.dragStart(g.stones[a].home);
    g.dragMove(Offset.lerp(g.stones[a].home, g.stones[b].home, .5)!);
    g.dragMove(g.stones[b].home);
    g.dragEnd();
  }

  bool ready(JoinGame g, int r) => g.phase == JoinPhase.round && g.round == r && g.canTap && g.quiet && !g.locked;

  /// A game waiting for the child in round [r] (earlier rounds solved).
  Future<JoinGame> atRound(int r, {Vector2? size}) async {
    final JoinGame g = JoinGame();
    await g.onLoad();
    g.onGameResize(size ?? Vector2(874, 402));
    g.start();
    for (int i = 0; i <= r; i++) {
      await until(g, () => ready(g, i));
      if (i < r) {
        final JoinRound jr = JoinGame.kRounds[i];
        for (int k = 0; k < jr.letters.length - 1; k++) {
          if (jr.holds(k) || jr.discovery) {
            await until(g, () => !g.locked);
            drag(g, k, k + 1);
          }
        }
      }
    }
    return g;
  }

  test('five rounds: two joins, the رَ discovery, a choice, the word رَسَمَ', () {
    const PaintLetter ra = PaintLetter.ra, sa = PaintLetter.sa, ma = PaintLetter.ma;
    expect(JoinGame.kRounds.map((JoinRound r) => r.letters).toList(), <List<PaintLetter>>[
      <PaintLetter>[sa, ma],
      <PaintLetter>[ma, sa],
      <PaintLetter>[ra, sa],
      <PaintLetter>[ma, ra, sa],
      <PaintLetter>[ra, sa, ma],
    ]);
    // The rule: only رَ can't hold the hand of the letter after it.
    for (final JoinRound r in JoinGame.kRounds) {
      for (int k = 0; k < r.letters.length - 1; k++) {
        expect(r.holds(k), r.letters[k] != ra);
      }
    }
    expect(<bool>[for (final JoinRound r in JoinGame.kRounds) r.discovery], <bool>[false, false, true, false, false]);
    // The last round spells the path's word.
    expect(JoinGame.kRounds.last.letters.map((PaintLetter l) => l.glyph).join(), PathStrings.wordRasama);
    // The demo shows one of each.
    expect(JoinGame.demoA.holds(0), isTrue);
    expect(JoinGame.demoB.holds(0), isFalse);
  });

  test('a link that holds: both sounds, praise, the stones fuse and fly into the bridge, a star', () async {
    final JoinGame g = await atRound(0);
    said.clear();
    sfx.clear();
    drag(g, 0, 1);
    expect(g.link, <int>[1]);
    expect(sfx, contains('join_join_chime'));
    await until(g, () => g.fusedGroups.isNotEmpty && g.fusedGroups.first.$3 >= 1);
    expect(g.fusedGroups.first.$1, <PaintLetter>[PaintLetter.sa, PaintLetter.ma]);
    await until(g, () => g.stars == 1);
    expect(said.take(3).toList(), <VoiceLine>[PaintSound.sa, PaintSound.ma, JoinVoice.joined1]);
    expect(g.deck[1], <List<PaintLetter>>[
      <PaintLetter>[PaintLetter.sa, PaintLetter.ma],
    ]);
    expect(g.wrongs, 0);
    await until(g, () => ready(g, 1));
    g.cancelForExit();
  });

  test('either direction works: dragging from the second stone to the first links them too', () async {
    final JoinGame g = await atRound(1);
    drag(g, 1, 0);
    expect(g.link, <int>[1]);
    expect(g.beats, contains('join:0:masa'));
    g.cancelForExit();
  });

  test('tap one stone then its neighbour: the same link (no dragging needed)', () async {
    final JoinGame g = await atRound(1);
    said.clear();
    g.tapAt(g.stones[0].home);
    expect(g.selected, 0);
    expect(said, <VoiceLine>[PaintSound.ma], reason: 'a tapped stone says its sound');
    g.tapAt(g.stones[1].home);
    expect(g.selected, isNull);
    expect(g.link, <int>[1]);
    g.cancelForExit();
  });

  test('round 3 is a discovery: رَ → سَ snaps, it counts as found (no mistake), two stepping stones', () async {
    final JoinGame g = await atRound(2);
    said.clear();
    drag(g, 0, 1);
    expect(g.link, <int>[-1]);
    expect(g.wrongs, 0);
    expect(g.totalWrongs, 0);
    await step(g, 3);
    expect(said.take(2).toList(), <VoiceLine>[PaintSound.ra, JoinVoice.raDiscovery]);
    expect(sfx, containsAll(<String>['join_snap', 'join_splash']));
    await until(g, () => g.stars == 3);
    expect(g.deck[3], <List<PaintLetter>>[
      <PaintLetter>[PaintLetter.ra],
      <PaintLetter>[PaintLetter.sa],
    ]);
    g.cancelForExit();
  });

  test('gentle mistakes: رَ → سَ snaps, nothing is lost; after two the link closes off and the right pair glows', () async {
    final JoinGame g = await atRound(3);
    final int starsBefore = g.stars;
    said.clear();
    drag(g, 1, 2);
    expect(g.wrongs, 1);
    expect(g.locked, isTrue, reason: 'a short pause to watch it snap');
    await step(g, 3);
    expect(said.take(2).toList(), <VoiceLine>[PaintSound.ra, JoinVoice.notThese]);
    expect(g.stars, starsBefore);
    expect(g.stones.every((JoinStone s) => s.state == 'idle'), isTrue, reason: 'the stones float back, still there');
    await until(g, () => !g.locked);
    drag(g, 2, 1);
    expect(g.wrongs, 2);
    expect(g.blocked, <bool>[false, true]);
    expect(g.beats, contains('simplified'));
    await until(g, () => !g.locked);
    drag(g, 1, 2);
    expect(g.wrongs, 2, reason: 'a closed link ignores more tries');
    await step(g, 1);
    expect(g.stones[0].glow, greaterThan(.1), reason: 'the pair that can hold glows');
    drag(g, 0, 1);
    expect(g.link, <int>[1, -1]);
    await until(g, () => g.stars == starsBefore + 1);
    expect(g.deck[4], <List<PaintLetter>>[
      <PaintLetter>[PaintLetter.ma, PaintLetter.ra],
      <PaintLetter>[PaintLetter.sa],
    ]);
    g.cancelForExit();
  });

  test('only neighbours hold hands; letting go over nothing pulls the ink back', () async {
    final JoinGame g = await atRound(3);
    drag(g, 0, 2);
    expect(g.link, <int>[0, 0]);
    expect(g.beats.last, 'notNeighbours');
    g.dragStart(g.stones[0].home);
    g.dragMove(g.stones[0].home + const Offset(0, 260));
    g.dragEnd();
    expect(g.beats.last, 'retract');
    expect(g.link, <int>[0, 0]);
    expect(g.wrongs, 0);
    g.cancelForExit();
  });

  test('hints: after a quiet spell Thaloub points and a finger traces the link', () async {
    final JoinGame g = await atRound(3);
    said.clear();
    await step(g, JoinGame.hintAfter + .2);
    expect(g.hints, 1);
    expect(g.hintT, greaterThan(0));
    expect(g.hintLink, 0, reason: 'مَ → رَ is the link that holds');
    expect(said.first, JoinVoice.hint);
    expect(sfx, contains('paint_hint_twinkle'));
    g.cancelForExit();
  });

  test('listen again: the ask then every stone, right to left, as often as wanted', () async {
    final JoinGame g = await atRound(4);
    said.clear();
    for (int i = 0; i < 2; i++) {
      g.tapAt(g.layout.replay);
      await step(g, 6);
    }
    final List<VoiceLine> once = <VoiceLine>[JoinVoice.word, PaintSound.ra, PaintSound.sa, PaintSound.ma];
    expect(said, <VoiceLine>[...once, ...once]);
    expect(g.replays, 2);
    expect(maxInFlight, 1);
    g.cancelForExit();
  });

  test('touches before the stones settle, or outside a round, do nothing', () async {
    final JoinGame g = JoinGame();
    await g.onLoad();
    g.onGameResize(Vector2(874, 402));
    g.start();
    await until(g, () => g.phase == JoinPhase.explain && g.stones.isNotEmpty);
    drag(g, 0, 1);
    expect(g.link, <int>[0], reason: 'the demo stones are Thaloub\'s');
    await until(g, () => g.phase == JoinPhase.round);
    expect(g.canTap, isFalse);
    drag(g, 0, 1);
    expect(g.joins, 1, reason: 'only the demo join');
    g.cancelForExit();
  });

  test('the intro: the bridge falls, the pen is pulled, a join and a snap are shown', () async {
    final JoinGame g = await atRound(0);
    final List<String> want = <String>['arrive', 'creak', 'collapse', 'broken', 'qalam', 'qalamOut', 'explain', 'demoJoin', 'join:0:sama', 'built:0', 'demoTry', 'snap:0:rasa', 'safe', 'yourTurn', 'round0:sa-ma'];
    int at = -1;
    for (final String b in want) {
      final int i = g.beats.indexOf(b, at + 1);
      expect(i, greaterThan(at), reason: '$b in ${g.beats}');
      at = i;
    }
    expect(g.qalamHeld, isTrue);
    expect(g.deck[0], isNotNull, reason: 'the demo block is the first piece of the bridge');
    expect(g.totalWrongs, 0, reason: 'the demo snap is Thaloub\'s, not the child\'s');
    g.cancelForExit();
  });

  test('layout: the painting covers the screen; stones, bridge and banks line up with it (phone and iPad)', () async {
    for (final Vector2 sz in <Vector2>[Vector2(874, 402), Vector2(1024, 768), Vector2(1366, 1024), Vector2(932, 430)]) {
      final JoinGame g = JoinGame();
      await g.onLoad();
      g.onGameResize(sz);
      final JoinLayout L = g.layout;
      // Cover: the painting fills the world on every side.
      expect(L.ox, lessThanOrEqualTo(.01));
      expect(L.oy, lessThanOrEqualTo(.01));
      expect(L.ox + JoinLayout.imgW * L.s, greaterThanOrEqualTo(g.worldWidth - .01));
      expect(L.oy + JoinLayout.imgH * L.s, greaterThanOrEqualTo(g.worldHeight - .01));
      for (final int n in <int>[2, 3]) {
        final List<Offset> sl = L.tiles(n);
        for (int i = 0; i < n; i++) {
          expect(sl[i].dx - JoinLayout.tileR, greaterThan(L.farX), reason: 'between the banks ($sz)');
          expect(sl[i].dx + JoinLayout.tileR, lessThan(L.standX - 40), reason: 'clear of Thaloub ($sz)');
          expect((sl[i] - L.replay).distance, greaterThan(JoinLayout.tileR + JoinLayout.replayR + 20));
          expect(sl[i].dy + JoinLayout.tileR, lessThan(L.slot(JoinLayout.segments - 1).dy - 10), reason: 'above the bridge ($sz)');
          if (i > 0) {
            expect(sl[i].dx, lessThan(sl[i - 1].dx), reason: 'read right to left');
            expect((sl[i] - sl[i - 1]).distance, greaterThan(JoinLayout.tileR * 2.9), reason: 'room for the ink and the hands ($sz)');
          }
        }
      }
      // The bridge: from Thaloub's bank, right to left and away into the
      // pond, each stone smaller with distance, all on screen.
      expect(L.slot(0).dx, lessThan(L.standX));
      for (int i = 1; i < JoinLayout.segments; i++) {
        expect(L.slot(i).dx, lessThan(L.slot(i - 1).dx));
        expect(L.slot(i).dy, lessThan(L.slot(i - 1).dy));
        expect(L.slabW(i), lessThan(L.slabW(i - 1)));
      }
      expect(L.far.dx, lessThan(L.slot(JoinLayout.segments - 1).dx));
      for (final Offset p in <Offset>[L.far, L.slot(0), Offset(L.thaloubX, L.floor), L.qalam]) {
        expect(p.dx, inInclusiveRange(60, g.worldWidth - 60), reason: '$p on screen ($sz)');
        expect(p.dy, inInclusiveRange(300, g.worldHeight - 40), reason: '$p on screen ($sz)');
      }
      expect(L.zoomAt(L.standX), greaterThan(L.zoomAt(L.farX)), reason: 'smaller further away');
      expect(L.replay.dx + JoinLayout.replayR, lessThan(g.worldWidth));
      g.cancelForExit();
    }
  });

  test('the bridge starts unbuilt and gains exactly one stone per real step (demo + 5 rounds)', () async {
    final JoinGame g = JoinGame();
    await g.onLoad();
    g.onGameResize(Vector2(874, 402));
    g.start();
    expect(g.deck.every((List<List<PaintLetter>>? d) => d == null), isTrue);
    await g.backdropLoaded;
    expect(g.backdrop, isNotNull, reason: 'the painted pond is bundled and loads');
    await until(g, () => g.phase == JoinPhase.yourTurn);
    expect(g.deck.where((List<List<PaintLetter>>? d) => d != null).length, 1, reason: 'only Thaloub\'s demonstration stone');
    g.cancelForExit();
  });

  test('audio files: effects bundled with CC0 credits; 21 guide slots, recorded iff delivered', () {
    final String pubspec = File('pubspec.yaml').readAsStringSync();
    for (final JoinSfx s in JoinSfx.values) {
      expect(File(s.path).existsSync(), isTrue, reason: s.path);
    }
    for (final PaintSound s in PaintSound.values) {
      expect(File(s.path).existsSync(), isTrue, reason: s.path);
    }
    expect(pubspec, contains('- assets/audio/join_sfx/'));
    final String credits = File('assets/audio/join_sfx/CREDITS.md').readAsStringSync();
    for (final JoinSfx s in JoinSfx.values.where((JoinSfx s) => s.file.startsWith('join_sfx/'))) {
      final String row = credits.split('\n').firstWhere((String l) => l.contains('`${s.file.split('/').last}.m4a`'), orElse: () => '');
      expect(row, contains('CC0 1.0'), reason: s.file);
    }
    expect(JoinVoice.values.length, 21);
    expect(JoinVoice.values.map((JoinVoice v) => v.file).toSet().length, 21);
    for (final JoinVoice v in JoinVoice.values) {
      expect(v.path, startsWith('assets/GamePlay6/Join'));
      expect(v.recorded, File(v.path).existsSync() && kJoinRecorded.contains(v.file));
      // No lip-sync data until the recording exists.
      if (!v.recorded) {
        expect(JoinGame.mouthAt(v, 1), 0);
      }
    }
    expect(kJoinMouth.keys.every(kJoinRecorded.contains), isTrue);
  });

  test('one voice at a time; leaving stops everything (no sound after exit)', () async {
    final JoinGame g = await atRound(2);
    expect(maxInFlight, 1);
    g.cancelForExit();
    expect(g.sound.bank.closed, isTrue);
    final int n = sfx.length;
    g.sound.play(JoinSfx.joinChime);
    expect(sfx.length, n);
  });

  test('all 21 recordings: delivered, declared, measured lengths, lip-sync data', () async {
    expect(File('pubspec.yaml').readAsStringSync(), contains('- assets/GamePlay6/'));
    expect(kJoinRecorded.length, 21);
    final ProcessResult which = await Process.run('which', <String>['ffprobe']);
    for (final JoinVoice v in JoinVoice.values) {
      expect(v.recorded, isTrue, reason: v.file);
      expect(File(v.path).lengthSync(), greaterThan(5000), reason: v.file);
      expect(kJoinMouth[v.file], isNotNull, reason: '${v.file} lip-sync');
      expect(kJoinMouth[v.file]!.any((double m) => m > .6), isTrue);
      expect(JoinGame.mouthAt(v, 0), lessThan(.2), reason: 'silent lead-in');
      expect(JoinGame.mouthAt(v, 99), 0);
      if (which.exitCode == 0) {
        final ProcessResult r = await Process.run('ffprobe', <String>['-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', v.path]);
        final double real = double.parse((r.stdout as String).trim());
        expect(v.duration.inMilliseconds / 1000, greaterThanOrEqualTo(real), reason: '${v.file} never cut short');
        expect(v.duration.inMilliseconds / 1000, lessThan(real + .01), reason: '${v.file} measured length');
      }
    }
  });
}
