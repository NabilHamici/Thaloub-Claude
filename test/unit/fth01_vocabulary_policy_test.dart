import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/data/content_pack/content_pack.dart';
import 'package:osratouna_fatha/domain/progress/game_checkpoint.dart';
import 'package:osratouna_fatha/engines/clip/ra_clip_game.dart';
import 'package:osratouna_fatha/engines/common/content_policy.dart';
import 'package:osratouna_fatha/engines/common/voice_line_director.dart';
import 'package:osratouna_fatha/engines/join/join_game.dart';
import 'package:osratouna_fatha/engines/ma_factory/ma_factory_game.dart';
import 'package:osratouna_fatha/engines/ma_intro/ma_intro_game.dart';
import 'package:osratouna_fatha/engines/paint/paint_game.dart';
import 'package:osratouna_fatha/engines/paint/paint_voice.dart';
import 'package:osratouna_fatha/engines/sa_balloons/sa_balloon_game.dart';
import 'package:osratouna_fatha/engines/sa_balloons/sa_balloons.dart';
import 'package:osratouna_fatha/engines/seen_clip/seen_clip_game.dart';
import 'package:osratouna_fatha/engines/thaloob_run/thaloob_run_game.dart';
import 'package:osratouna_fatha/engines/trail/trail_game.dart';
import 'package:osratouna_fatha/features/ra_run/ra_run_config.dart';

/// FTH-01 vocabulary policy (VOCAB-01 + the Stage 6 clarification): the
/// child meets only رَ، سَ، مَ and the approved word «رَسَمَ» where the PDF
/// places it. No example word (مَوْزَة, سَمَكَة, رُمّانة …) is shown, said,
/// used as a round or restored from an old save, in any of the nine steps.
///
/// The nine steps are played end to end with every recording "playing" for
/// its real length (from the asset manifest), and everything heard is
/// recorded. Structural checks run on every frame.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Recordings that carry example vocabulary or belong to a removed round.
  const Map<String, String> forbiddenAudio = <String, String>{
    'assets/GamePlay1/JustLikeRacama.m4a': 'step 1 «… مِثْلَ رَسَمَ» example (before the word is measured)',
    'assets/packs/fatha_1_0_0/audio/FTH-01-WORD-RASAMA.m4a': 'step 1 legacy word burst',
    'assets/GamePlay2/JustLikeSamaka.m4a': 'step 3 «سَمَكَة» example',
    'assets/GamePlay3/SaBalloon11_Transition_Fly.m4a': 'step 4 flight to the removed سمكة roof',
    'assets/GamePlay3/SaBalloon12_WordIntro_Samaka.m4a': 'step 4 «سَمَكَة» round',
    'assets/GamePlay3/SaBalloon13_Swarm_PopForSamaka.m4a': 'step 4 «سَمَكَة» round',
    'assets/GamePlay3/SaBalloon14_Hint_Samaka.m4a': 'step 4 «سَمَكَة» round',
    'assets/GamePlay3/SaBalloon15_Catch_Samaka.m4a': 'step 4 «سَمَكَة» round',
    'assets/GamePlay3/SaBalloon16_Round2_Complete.m4a': 'step 4 «سَمَكَة» round',
    'assets/GamePlay3/SaBalloon17_SayIt_Samaka.m4a': 'step 4 «سَمَكَة» round',
    'assets/GamePlay4/MaIntro07_Mawza.m4a': 'step 5 «مَوْزَة» example',
    'assets/GamePlay4/MaFactory09_Stage1Done.m4a': 'step 6 hand-over to the removed fruit hall',
    'assets/GamePlay4/MaFactory10_NextRoom.m4a': 'step 6 gate to the removed fruit hall',
    'assets/GamePlay4/MaFactory11_FindBananas.m4a': 'step 6 banana hall',
    'assets/GamePlay4/MaFactory12_CatchBanana_1.m4a': 'step 6 banana hall',
    'assets/GamePlay4/MaFactory13_CatchBanana_2.m4a': 'step 6 banana hall',
    'assets/GamePlay4/MaFactory14_CatchBanana_3.m4a': 'step 6 banana hall',
    'assets/GamePlay4/MaFactory15_WrongFruit.m4a': 'step 6 fruit distractors',
    'assets/GamePlay4/MaFactory16_HintBanana.m4a': 'step 6 banana hall',
    'assets/GamePlay4/MaFactory17_SayIt.m4a': 'step 6 old say-it, shown with the «مَوْزَة» card',
  };

  /// Example words, as skeletons (no harakat). Fragments catch words split
  /// across text spans (س + مكة, مَ + وْزَة, رُ + مّانة).
  const List<String> forbiddenWords = <String>['موزة', 'وزة', 'سمكة', 'مكة', 'رمانة', 'مانة', 'تفاحة', 'جزرة', 'كعكة'];

  /// Where those words still exist in code, and why a child cannot meet them.
  const Map<String, String> dormant = <String, String>{
    'lib/engines/sa_balloons/sa_balloons.dart': 'samakaCard: only for TargetKind.samaka, which the pack validator refuses',
    'lib/engines/seen_clip/seen_stage_paint.dart': 'word card: drawn only after wordAt is set, inside kTeachExampleWords',
    'lib/engines/seen_clip/seen_paint.dart': 'legacy HTML frame painter: no caller in the app',
    'lib/engines/ma_common/ma_art.dart': 'wordCard: no caller since the factory say-it shows the letter',
    'lib/engines/clip/clip_scene_paint.dart': 'fruitAndWord: legacy timeline only, and gated by kTeachExampleWords',
  };

  group('static: content and code', () {
    test('the letters-only switches are off', () {
      expect(kTeachExampleWords, isFalse);
      expect(kHomeShowsAdventureWords, isFalse);
    });

    test('the shipped pack teaches only رَ سَ مَ and the word رَسَمَ; no example-word ids anywhere', () {
      final ContentPack p = ContentCatalog.fatha;
      expect(p.letters.keys.toSet(), <String>{'ra', 'sa', 'ma'});
      expect(p.word.text, 'رَسَمَ');
      final String raw = File('assets/content/${p.contentVersion}.json').readAsStringSync().toLowerCase();
      for (final String id in <String>['samaka', 'banana', 'apple', 'carrot', 'cupcake', 'mawza', 'fish', 'fruit']) {
        expect(raw, isNot(contains(id)), reason: 'pack mentions $id');
      }
      for (final String w in forbiddenWords) {
        expect(_skeleton(raw), isNot(contains(w)), reason: 'pack contains $w');
      }
    });

    test('example words survive in code only at the known dormant painters', () {
      final Map<String, int> found = <String, int>{};
      for (final FileSystemEntity e in Directory('lib').listSync(recursive: true)) {
        if (e is! File || !e.path.endsWith('.dart')) {
          continue;
        }
        int line = 0;
        for (final String l in e.readAsLinesSync()) {
          line++;
          final String code = l.trimLeft();
          if (code.startsWith('//')) {
            continue;
          }
          for (final RegExpMatch m in RegExp(r"'([^']*)'").allMatches(code)) {
            final String lit = _skeleton(m.group(1)!);
            if (forbiddenWords.any(lit.contains)) {
              found.update(e.path, (int n) => n + 1, ifAbsent: () => 1);
              expect(dormant.keys, contains(e.path), reason: 'new example word at ${e.path}:$line: ${m.group(0)}');
            }
          }
        }
      }
      expect(found.keys.toSet(), dormant.keys.toSet(), reason: 'update the dormant list when one is deleted');
    });

    test('the forbidden recordings are real files (the list is not stale)', () {
      for (final String path in forbiddenAudio.keys) {
        expect(File(path).existsSync(), isTrue, reason: path);
      }
    });
  });

  group('runtime: all nine steps played end to end', () {
    late Map<String, int> lengthMs;
    late double clock;
    late List<(double, Completer<void>)> pending;
    late List<String> heard;

    setUpAll(() {
      final Map<String, Object?> m = jsonDecode(File('assets/content/asset_manifest.json').readAsStringSync()) as Map<String, Object?>;
      lengthMs = <String, int>{
        for (final Map<String, Object?> r in (m['assets']! as List<Object?>).cast<Map<String, Object?>>())
          if (r['durationMs'] != null) r['path']! as String: r['durationMs']! as int,
      };
    });

    setUp(() {
      clock = 0;
      pending = <(double, Completer<void>)>[];
      heard = <String>[];
      AudioManager.instance.resetSessionForTest();
      Future<void> voice(String path, {Duration? silent}) {
        heard.add(path);
        final Completer<void> c = Completer<void>();
        pending.add((clock + (lengthMs[path] ?? silent?.inMilliseconds ?? 1000) / 1000, c));
        return c.future;
      }

      AudioManager.instance.debugVoicePlayHook = voice;
      // Director lines (recorded, or a silent slot for an undelivered file)
      // run on the game clock too.
      VoiceLineDirector.debugPlay = (VoiceLine v) => voice(v.path, silent: v.duration);
      AudioManager.instance.debugPackPlayHook = heard.add;
      AudioManager.instance.debugRunnerPlayHook = (String path, String channel) async => heard.add(path);
      AudioManager.instance.debugAdventurePlayHook = (String path) async => heard.add(path);
      final TestDefaultBinaryMessenger bm = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      bm.setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers.global'), (MethodCall call) async => null);
      bm.setMockMethodCallHandler(const MethodChannel('xyz.luan/audioplayers'), (MethodCall call) async => 1);
    });

    tearDown(() {
      VoiceLineDirector.debugPlay = null;
      AudioManager.instance.resetSessionForTest();
    });

    /// Plays [g] at 60 fps until it completes; [check] runs every frame.
    Future<void> play(FlameGame g, {required void Function() start, required bool Function() done, void Function()? check, double max = 420}) async {
      await g.onLoad();
      g.onGameResize(Vector2(874, 402));
      start();
      while (!done() && clock < max && !_ended(g)) {
        g.update(1 / 60);
        clock += 1 / 60;
        for (final (double, Completer<void>) p in List<(double, Completer<void>)>.of(pending)) {
          if (clock >= p.$1) {
            pending.remove(p);
            p.$2.complete();
          }
        }
        check?.call();
        await Future<void>.delayed(Duration.zero);
      }
      // Some games hand over to the path after a short real-time delay
      // (game time runs faster than real time here).
      for (int i = 0; i < 100 && !done(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
      expect(done(), isTrue, reason: '${g.runtimeType} did not finish (clock ${clock.toStringAsFixed(1)}, ${_where(g)}, pending ${pending.length})');
      await Future<void>.delayed(const Duration(milliseconds: 700));
    }

    void nothingForbiddenHeard(String step) {
      final List<String> bad = heard.where(forbiddenAudio.containsKey).toList();
      expect(bad, isEmpty, reason: '$step played: ${bad.map((String p) => '$p (${forbiddenAudio[p]})').join(', ')}');
      expect(heard, isNotEmpty, reason: '$step played nothing: the audit would be empty');
    }

    const Set<String> taught = <String>{'ra', 'sa', 'ma'};

    test('step 1 رَ intro: three «رَ», then «دَوْرُكَ الآن»; no scene 3 / رَسَمَ example', () async {
      bool fin = false;
      final RaClipGame g = RaClipGame(onComplete: () => fin = true);
      await play(g, start: g.start, done: () => fin, check: () {
        expect(g.phase.name, isNot(startsWith('scene3')));
        expect(g.directorLive, isTrue, reason: 'the legacy timeline (with its example card) is never used');
      });
      nothingForbiddenHeard('step 1');
    });

    test('step 2 runner: only رَ on the path (سَ and مَ are not introduced yet)', () async {
      bool fin = false;
      final ThaloobRunGame g = ThaloobRunGame(onComplete: () => fin = true)..autoPlay = true;
      expect(g.distractors, isEmpty);
      await play(g, start: () {
        g.start();
        g.debugEndCountdown(); // the countdown runs on real-time timers
        // The run ends at the finish dock, which waits for the child's tap
        // (its own tap test is in the runner tests).
      }, done: () => fin || g.state == 'end', check: () {
        expect(g.objs.where((RaRunObj o) => o.kind == RaRunObjKind.orb && o.text.isNotEmpty), isEmpty);
      });
      expect(g.targetLetter, PaintLetter.ra);
      nothingForbiddenHeard('step 2');
    });

    test('step 3 سَ intro: the fish may leap (story), but no «سمكة» card and no word line', () async {
      bool fin = false;
      final SeenClipGame g = SeenClipGame(onComplete: () => fin = true);
      await play(g, start: g.start, done: () => fin, check: () {
        expect(g.wordAt, lessThan(0), reason: 'the word card never appears');
      });
      nothingForbiddenHeard('step 3');
    });

    test('step 4 سَ balloons: one سَ round, سَ only (no decoy letters); no سمكة round', () async {
      bool fin = false;
      final SaBalloonGame g = SaBalloonGame(onComplete: () => fin = true)..autoTaps = true;
      await play(g, start: g.start, done: () => fin, check: () {
        for (final BalloonTarget t in g.targets) {
          expect(t.kind, TargetKind.seen);
          expect(t.decoy, isNull, reason: 'step 4 shows سَ only');
        }
      });
      expect(g.rounds.length, 1);
      nothingForbiddenHeard('step 4');
    });

    test('step 5 مَ intro: three «مَ», then repeat-after-me; no banana and no «مَوْزَة»', () async {
      bool fin = false;
      final MaIntroGame g = MaIntroGame(onComplete: () => fin = true);
      await play(g, start: g.start, done: () => fin, check: () {
        expect(g.phase, isNot(MaIntroPhase.banana));
      });
      nothingForbiddenHeard('step 5');
    });

    test('step 6 مَ factory: one hall of letter cubes; no fruit, no gate, no word card', () async {
      bool fin = false;
      final MaFactoryGame g = MaFactoryGame(onComplete: () => fin = true)..autoPush = true;
      await play(g, start: g.start, done: () => fin, check: () {
        expect(g.phase, isNot(MaFactoryPhase.toNext));
        for (final MaItem i in g.items) {
          expect(<MaItemKind>{MaItemKind.maCube, MaItemKind.raCube, MaItemKind.saCube}, contains(i.kind));
        }
      });
      nothingForbiddenHeard('step 6');
    });

    test('step 7 paint: bubbles carry only رَ سَ مَ', () async {
      bool fin = false;
      final PaintGame g = PaintGame(onComplete: () => fin = true)..autoPlay = true;
      await play(g, start: g.start, done: () => fin, check: () {
        for (final PaintBubble b in g.bubbles) {
          expect(taught, contains(b.letter.name));
        }
      });
      nothingForbiddenHeard('step 7');
    });

    test('step 8 bridge: only رَ سَ مَ; the one word built is رَسَمَ', () async {
      bool fin = false;
      final JoinGame g = JoinGame(onComplete: () => fin = true)..autoPlay = true;
      for (final JoinRound r in g.rounds) {
        expect(r.letters.every((PaintLetter l) => taught.contains(l.name)), isTrue);
      }
      expect(g.rounds.last.letters.map((PaintLetter l) => l.glyph).join(), 'رَسَمَ');
      await play(g, start: g.start, done: () => fin);
      nothingForbiddenHeard('step 8');
    });

    test('step 9 trail: only رَ سَ مَ; other words on cards are exactly the two pending a decision', () async {
      bool fin = false;
      final TrailGame g = TrailGame(onComplete: () => fin = true)..autoPlay = true;
      final Set<String> shown = <String>{};
      await play(g, start: g.start, done: () => fin, check: () {
        for (final TrailCard c in g.cards) {
          expect(c.letters.every((PaintLetter l) => taught.contains(l.name)), isTrue);
          if (!c.isWord && c.alpha > 0) {
            shown.add(c.letters.map((PaintLetter l) => l.glyph).join());
          }
        }
      });
      // PENDING CLIENT DECISION (docs/stage6_remaining_work.md, D-VOCAB-02):
      // round 4's distractor cards are real Arabic words; a wrong card reads
      // itself. Any other word here fails this test.
      expect(shown.difference(<String>{'سَمَرَ', 'مَرَسَ'}), isEmpty);
      nothingForbiddenHeard('step 9');
    });
  });

  group('old saves never bring removed rounds back', () {
    test('every v1 step 4 / step 6 checkpoint migrates into today\'s rounds only', () {
      GameCheckpoint c(int next, Map<String, Object?> s) => GameCheckpoint(stateVersion: 1, nextRound: next, roundsCompleted: next, state: s);
      for (final (int, String, int) k in <(int, String, int)>[(0, 'play', 0), (0, 'play', 2), (0, 'say', 3), (1, 'play', 0), (1, 'say', 1), (2, 'play', 0)]) {
        final GameCheckpoint? up = SaBalloonGame.migrateV1(c(k.$1, <String, Object?>{'stage': k.$2, 'found': k.$3, 'pops': 1, 'hints': 0}));
        expect(up, isNotNull, reason: '$k');
        expect(up!.nextRound, lessThanOrEqualTo(SaBalloonGame.kRounds.length), reason: 'no round past the one سَ round');
        expect(SaBalloonGame.kRounds.every(((TargetKind, int) r) => r.$1 == TargetKind.seen), isTrue);
      }
      Map<String, Object?> st(String stage, int found) => <String, Object?>{'stage': stage, 'found': found, 'dist': 2600, 'wrong_catches': 0, 'missed': 0, 'hints': 0};
      for (final (int, String, int) k in <(int, String, int)>[(0, 'play', 0), (0, 'play', 2), (1, 'play', 0), (1, 'play', 2), (1, 'say', 3), (2, 'play', 0)]) {
        final GameCheckpoint? up = MaFactoryGame.migrateV1(c(k.$1, st(k.$2, k.$3)));
        expect(up, isNotNull, reason: '$k');
        expect(up!.nextRound, lessThanOrEqualTo(MaFactoryGame.kStages.length), reason: 'no hall past the one مَ hall');
        expect(MaFactoryGame.kStages.single.$1, MaItemKind.maCube);
      }
      // Full restores from each of these, played to the end with nothing
      // forbidden heard, are in sa_balloon_checkpoint_test and
      // ma_factory_checkpoint_test; through the path in step_resume_test.
    });
  });
}

/// The game reached its last phase (its completion callback may still be
/// on a real-time timer).
bool _ended(FlameGame g) => switch (g) {
      MaFactoryGame f => f.phase == MaFactoryPhase.done,
      ThaloobRunGame r => r.state == 'end',
      SaBalloonGame b => b.phase == BalloonPhase.done,
      _ => false,
    };

String _where(FlameGame g) => switch (g) {
      MaFactoryGame f => 'phase ${f.phase} voice ${f.voice.now} log ${f.voice.log.map((v) => v.name).join(',')} finished ${f.voice.finished.map((v) => v.name).join(',')} busy ${f.thaloob.actor.busy} actor ${f.thaloob.actor.name} speed ${f.speed} phaseT ${f.phaseT.toStringAsFixed(1)}',
      ThaloobRunGame r => 'state ${r.state} caught ${r.collected}',
      _ => '',
    };

/// Arabic text without harakat, shadda, sukun or tatweel.
String _skeleton(String s) => s.replaceAll(RegExp('[ً-ٰٟـ]'), '');
