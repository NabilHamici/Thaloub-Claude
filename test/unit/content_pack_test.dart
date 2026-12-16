import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/arabic/arabic_joining.dart';
import 'package:osratouna_fatha/data/content_pack/content_pack.dart';
import 'package:osratouna_fatha/data/content_pack/pack_sources.dart';
import 'package:osratouna_fatha/domain/progress/progress_ids.dart';
import 'package:osratouna_fatha/engines/join/join_game.dart';
import 'package:osratouna_fatha/engines/ma_factory/ma_factory_game.dart';
import 'package:osratouna_fatha/engines/paint/paint_game.dart';
import 'package:osratouna_fatha/engines/paint/paint_voice.dart';
import 'package:osratouna_fatha/engines/sa_balloons/sa_balloon_game.dart';
import 'package:osratouna_fatha/engines/sa_balloons/sa_balloons.dart';
import 'package:osratouna_fatha/engines/thaloob_run/thaloob_run_game.dart';
import 'package:osratouna_fatha/engines/trail/trail_game.dart';
import 'package:osratouna_fatha/features/ra_run/ra_run_config.dart';

/// Stage 5–6: the four PDF engines load the shipped pack and a second
/// fixture (DATA-01, p5, p26, p29); the pack and the asset manifest are
/// versioned and checksummed (CONTENT-01, p25–26, p29).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the shipped pack and the fixture pack are versioned and checksummed', () {
    expect(File('assets/content/fatha_2.1.0.json').readAsStringSync(), fathaPackSource);
    expect(File('assets/content/fixture_2.1.0.json').readAsStringSync(), fixturePackSource);

    final ContentPack fatha = ContentCatalog.fatha;
    final ContentPack fixture = ContentCatalog.fixture;
    expect(fatha.format, 2);
    expect(fatha.id, 'fatha');
    expect(fatha.contentVersion, 'fatha_2.1.0');
    expect(fatha.contentVersion, FathaIds.contentVersion, reason: 'records carry the pack version');
    expect(fatha.adventureId, 'FTH-01');
    expect(fatha.engineIds, EngineIds.all.toSet());
    expect(fatha.word.text, 'رَسَمَ');
    expect(fatha.letters.keys, <String>['ra', 'sa', 'ma']);
    expect(fixture.id, 'fixture');
    expect(fixture.contentVersion, 'fixture_2.1.0');
    expect(fixture.adventureId, 'FTH-FIX');
    expect(fixture.engineIds, EngineIds.all.toSet());
    expect(fixture.checksum, isNot(fatha.checksum));

    fatha.verifyFiles(Directory.current);
    fixture.verifyFiles(Directory.current);
  });

  test('the shipped pack is the nine-step journey after VOCAB-01', () {
    final SaBalloonGame balloons = SaBalloonGame();
    expect(balloons.engineId, EngineIds.popCatch);
    expect(balloons.contentVersion, 'fatha_2.1.0');
    expect(balloons.skin, 'lantern_rooftops');
    expect(balloons.activity.skinTint, isNull, reason: 'the original scene art');
    // One سَ round (the سمكة round is gone). Client decision (2026-12-14):
    // step 4 shows سَ only — no decoy letters.
    expect(balloons.rounds, <(TargetKind, int)>[(TargetKind.seen, 3)]);
    expect(balloons.decoys, <List<PaintLetter>>[<PaintLetter>[]]);
    expect(balloons.slotCount, 3);

    final MaFactoryGame factory = MaFactoryGame();
    expect(factory.engineId, EngineIds.popCatch);
    // One مَ hall (the banana hall and fruit decoys are gone).
    expect(factory.stages.map((e) => e.$1), <MaItemKind>[MaItemKind.maCube]);
    expect(factory.stages.single.$2, <MaItemKind>[MaItemKind.raCube, MaItemKind.saCube]);
    expect(MaFactoryGame.perStage, 3);

    final PaintGame paint = PaintGame();
    expect(paint.engineId, EngineIds.popCatch);
    expect(paint.skin, 'sound_paint');
    paint.round = 0;
    expect(paint.target, PaintLetter.sa);
    expect(paint.letterSet, <PaintLetter>[PaintLetter.ra, PaintLetter.sa, PaintLetter.ma]);
    expect(paint.demoLetter, PaintLetter.sa);
    expect(identical(paint.target, PaintLetter.sa), isTrue, reason: 'built-in letters are reused, so the journey plays as before');
    expect(PaintGame.kRounds.length, 6);

    final ThaloobRunGame run = ThaloobRunGame();
    expect(run.engineId, EngineIds.thaloobRun);
    expect(run.targetGlyph, 'رَ');
    expect(run.quota, 3);
    // Step 2 comes before the سَ and مَ intros: no distractor letters (p3).
    expect(run.distractors, isEmpty);
    expect(RaRunConfig.quota, 3);
    expect(RaRunConfig.speed, 340);

    final JoinGame join = JoinGame();
    expect(join.engineId, EngineIds.waslMagic);
    expect(join.rounds.last.letters.map((PaintLetter l) => l.glyph).join(), 'رَسَمَ');

    final TrailGame trail = TrailGame();
    expect(trail.engineId, EngineIds.soundTrail);
    expect(trail.wordLetters.map((PaintLetter l) => l.name), <String>['ra', 'sa', 'ma']);
    expect(trail.audioPath(PaintLetter.ra), PaintSound.ra.path);
    expect(trail.audioPath(PaintLetter.sa), PaintSound.sa.path);
    expect(trail.audioPath(PaintLetter.ma), PaintSound.ma.path);

    expect(FathaIds.steps, hasLength(9));
    expect(FathaIds.steps, isNot(contains(FathaIds.observerStep)));
  });

  test('the fixture swaps letters (ك/م/ش), audio, decoys and skins through the same engine classes', () {
    final ContentPack pack = ContentCatalog.fixture;
    // PDF p26: «ك/م/ش or placeholder colours», by JSON/manifest only.
    expect(pack.letters.keys, containsAll(<String>['kaf', 'sheen', 'dal']));
    for (final String id in <String>['kaf', 'sheen', 'dal']) {
      expect(pack.letters[id]!.audio, 'assets/audio/ui/placeholder_ui_pop.wav', reason: 'a labelled placeholder, not a fake recording');
    }

    final PaintGame paint = PaintGame(pack: pack);
    final PaintGame paintOriginal = PaintGame();
    paint.round = 0;
    expect(paint.runtimeType, paintOriginal.runtimeType);
    expect(paint.skin, 'sound_paint_alt');
    expect(paint.activity.skinTint, isNotNull);
    expect(paint.letterSet.map((PaintLetter l) => l.glyph), <String>['كَ', 'مَ', 'شَ']);
    expect(paint.target!.glyph, 'كَ');
    expect(paint.target!.sound.path, 'assets/audio/ui/placeholder_ui_pop.wav');
    expect(paint.rounds.length, paintOriginal.rounds.length);

    final SaBalloonGame balloons = SaBalloonGame(pack: pack);
    expect(balloons.runtimeType, SaBalloonGame().runtimeType);
    expect(balloons.skin, 'lantern_rooftops_alt');
    expect(balloons.rounds, <(TargetKind, int)>[(TargetKind.seen, 2), (TargetKind.seen, 2)]);
    expect(balloons.decoys.map((List<PaintLetter> d) => d.map((PaintLetter l) => l.glyph).join(' ')).toList(), <String>['كَ', 'دَ كَ']);

    final MaFactoryGame factory = MaFactoryGame(pack: pack);
    expect(factory.runtimeType, MaFactoryGame().runtimeType);
    expect(factory.skin, 'letter_factory_alt');
    expect(factory.stages.single.$2, <MaItemKind>[MaItemKind.saCube]);

    final ThaloobRunGame run = ThaloobRunGame(pack: pack);
    expect(run.runtimeType, ThaloobRunGame().runtimeType);
    expect(run.skin, 'notebook_run_alt');
    expect(run.targetGlyph, 'كَ');
    expect(run.quota, 2);
    expect(run.distractors.map((PaintLetter l) => l.glyph), <String>['شَ', 'مَ'], reason: 'three letters on the path (p14)');

    final JoinGame join = JoinGame(pack: pack);
    expect(join.runtimeType, JoinGame().runtimeType);
    expect(join.skin, 'reading_bridge_alt');
    // The joining rule comes from Unicode, not from a letter list (p13, p22).
    expect(join.rounds[0].holds(0), isTrue, reason: 'كَ joins شَ');
    expect(join.rounds[2].holds(0), isFalse, reason: 'رَ never joins the next letter');
    expect(join.rounds[3].holds(0), isFalse, reason: 'دَ never joins the next letter');
    expect(join.rounds[3].holds(1), isTrue, reason: 'كَ joins مَ');
    expect(join.rounds.last.letters.map((PaintLetter l) => l.glyph).join(), 'رَسَمَ', reason: 'the only approved word with a recording');

    final TrailGame trail = TrailGame(pack: pack);
    expect(trail.runtimeType, TrailGame().runtimeType);
    expect(trail.skin, 'colour_valley_alt');
    expect(trail.packCards.first.map((PaintLetter l) => l.name), <String>['ma', 'sa', 'ra']);
  });

  test('no invented words: every 3-letter join or trail row that is not the pack word is never called a word', () {
    for (final ContentPack pack in <ContentPack>[ContentCatalog.fatha, ContentCatalog.fixture]) {
      final Map<String, Object?> trail = pack.activities['trail']!.raw;
      expect(trail['itemId'], pack.word.itemId);
      expect(pack.word.text, 'رَسَمَ');
      final List<Map<String, Object?>> join = pack.activities['join']!.rounds;
      expect((join.last['letters']! as List).join(','), pack.word.letters.join(','));
    }
  });

  test('fatha games read the same rounds the checkpoint parser accepts', () {
    final PaintGame paint = PaintGame();
    expect(paint.rounds.map(((PaintLetter, List<PaintLetter>) r) => r.$1.name).toList(), PaintGame.kRounds.map(((PaintLetter, List<PaintLetter>) r) => r.$1.name).toList());
    final JoinGame join = JoinGame();
    expect(join.rounds.map((JoinRound r) => r.letters.map((PaintLetter l) => l.name).join()).toList(), JoinGame.kRounds.map((JoinRound r) => r.letters.map((PaintLetter l) => l.name).join()).toList());
    final TrailGame trail = TrailGame();
    expect(trail.wordLetters.map((PaintLetter l) => l.name).join(), TrailGame.rasama.map((PaintLetter l) => l.name).join());
    expect(trail.packCards.length, TrailGame.cardWords.length);
    final SaBalloonGame balloons = SaBalloonGame();
    expect(balloons.rounds, SaBalloonGame.kRounds);
    final MaFactoryGame factory = MaFactoryGame();
    expect(factory.stages.map((e) => e.$1.name).toList(), MaFactoryGame.kStages.map((e) => e.$1.name).toList());
    final ThaloobRunGame run = ThaloobRunGame();
    expect(run.quota, RaRunConfig.quota);
    expect(run.targetGlyph, RaRunConfig.target);
  });

  group('invalid packs are rejected and no game is built from them', () {
    void rejects(void Function(Map<String, Object?> body) change, String why) {
      final Map<String, Object?> body = _body();
      change(body);
      expect(() => ContentPack.parse(_signed(body)), throwsA(isA<ContentPackException>()), reason: why);
    }

    Map<String, Object?> act(Map<String, Object?> body, String id) =>
        (body['activities']! as List<Object?>).cast<Map<String, Object?>>().firstWhere((Map<String, Object?> a) => a['id'] == id);

    test('document level', () {
      expect(() => ContentPack.parse('{'), throwsA(isA<ContentPackException>()));
      expect(() => ContentPack.parse(fathaPackSource.replaceFirst(ContentCatalog.fatha.checksum, '0' * 64)), throwsA(isA<ContentPackException>()));
      rejects((Map<String, Object?> b) => b['format'] = 1, 'old format');
      rejects((Map<String, Object?> b) => act(b, 'ra_run')['engineId'] = 'search_discover', 'deferred engine G03');
      rejects((Map<String, Object?> b) => act(b, 'ra_run')['skin'] = 'nowhere', 'undefined skin');
    });

    test('content rules (introduced-only distractors, VOCAB-01, logical Unicode)', () {
      rejects((Map<String, Object?> b) => act(b, 'ra_run')['distractors'] = <String>['sa'], 'سَ on the step-2 path before it is introduced (p3)');
      rejects((Map<String, Object?> b) => (act(b, 'sa_balloons')['rounds']! as List<Object?>).add(<String, Object?>{'target': 'samaka', 'count': 1, 'decoys': <String>[]}), 'the سمكة round (VOCAB-01)');
      rejects((Map<String, Object?> b) => ((act(b, 'sa_balloons')['rounds']! as List<Object?>).first! as Map<String, Object?>)['decoys'] = <String>['ma'], 'مَ before step 5');
      rejects((Map<String, Object?> b) => (act(b, 'ma_factory')['rounds']! as List<Object?>).add(<String, Object?>{'target': 'banana', 'count': 3, 'decoys': <String>['apple']}), 'the banana hall (VOCAB-01)');
      rejects((Map<String, Object?> b) => ((b['letters']! as List<Object?>).first! as Map<String, Object?>)['glyph'] = 'ﺭَ', 'a presentation form instead of logical Unicode');
      rejects((Map<String, Object?> b) => ((b['letters']! as List<Object?>).first! as Map<String, Object?>)['glyph'] = 'ر', 'no fatha');
      rejects((Map<String, Object?> b) => (b['word']! as Map<String, Object?>)['text'] = 'رسم', 'word without its diacritics');
      rejects((Map<String, Object?> b) => act(b, 'ra_run')['quota'] = 4, 'more catches than the run has slots');
      rejects((Map<String, Object?> b) => ((act(b, 'join')['rounds']! as List<Object?>).last! as Map<String, Object?>)['letters'] = <String>['ma', 'sa', 'ra'], 'a word round that is not the approved word');
    });

    test('transfer words: only specialist-approved entries from taught letters (PDF p28)', () {
      Map<String, Object?> withWord(Map<String, Object?> w) => _body()..['transferWords'] = <Object?>[w];
      final ContentPack ok = ContentPack.parse(_signed(withWord(<String, Object?>{'itemId': 'schema_check', 'text': 'سَ', 'approvedBy': 'specialist', 'approvedAt': '2027-01-01'})));
      expect(ok.transferWords.single.itemId, 'schema_check', reason: 'the schema accepts an approved entry (a single taught letter as test data: no word is invented)');
      rejects((Map<String, Object?> b) => b['transferWords'] = <Object?>[<String, Object?>{'itemId': 'p', 'text': 'سَ', 'approvedBy': '', 'approvedAt': '2027-01-01'}], 'no approver');
      rejects((Map<String, Object?> b) => b['transferWords'] = <Object?>[<String, Object?>{'itemId': 'p', 'text': 'كَ', 'approvedBy': 'x', 'approvedAt': '2027-01-01'}], 'letters the pack does not teach');
      rejects((Map<String, Object?> b) => b['transferWords'] = <Object?>[<String, Object?>{'itemId': 'p', 'text': 'رَسَمَ', 'approvedBy': 'x', 'approvedAt': '2027-01-01'}], 'the adventure word is not a transfer word');
      rejects((Map<String, Object?> b) => b.remove('transferWords'), 'the field is required (empty until approved)');
    });

    test('a bad asset hash fails before anything is applied', () {
      final Map<String, Object?> broken = _body();
      ((broken['assets']! as List<Object?>)[0]! as Map<String, Object?>)['sha256'] = 'a' * 64;
      final ContentPack parsed = ContentPack.parse(_signed(broken));
      expect(() => parsed.verifyFiles(Directory.current), throwsA(isA<ContentPackException>()));
      final Map<String, Object?> manifest = _body();
      (manifest['assetManifest']! as Map<String, Object?>)['sha256'] = 'b' * 64;
      expect(() => ContentPack.parse(_signed(manifest)).verifyFiles(Directory.current), throwsA(isA<ContentPackException>()));
      expect(ContentCatalog.fatha.activities['sa_balloons']!.skin, 'lantern_rooftops');
    });
  });

  test('the asset manifest covers every bundled asset with a working checksum (CONTENT-01)', () {
    final Map<String, Object?> manifest = jsonDecode(File(ContentCatalog.fatha.assetManifest.path).readAsStringSync()) as Map<String, Object?>;
    final List<Map<String, Object?>> rows = (manifest['assets']! as List<Object?>).cast<Map<String, Object?>>();
    final Map<String, Map<String, Object?>> byPath = <String, Map<String, Object?>>{for (final Map<String, Object?> r in rows) r['path']! as String: r};
    // p26 fields.
    for (final Map<String, Object?> r in rows) {
      final Set<String> base = <String>{'assetId', 'type', 'locale', 'path', 'sha256', 'durationMs', 'approvalStatus'};
      final bool speech = r['type'] == 'voice' || r['type'] == 'phoneme' || r['approvalStatus'] == 'placeholder';
      expect(r.keys.toSet(), speech ? <String>{...base, 'voiceOnsetMs', 'voiceOffsetMs'} : base, reason: '${r['path']}');
      if (speech) {
        final int on = r['voiceOnsetMs']! as int, off = r['voiceOffsetMs']! as int;
        expect(on >= 0 && off > on && off <= (r['durationMs']! as int), isTrue, reason: '${r['path']} markers $on–$off');
      }
      final File f = File(r['path']! as String);
      expect(f.existsSync(), isTrue, reason: '${r['path']}');
      expect(sha256.convert(f.readAsBytesSync()).toString(), r['sha256'], reason: '${r['path']} changed since the manifest was built');
    }
    // Every file in a bundled folder is listed (no asset missing from the manifest).
    const List<String> dirs = <String>['assets/GamePlay1', 'assets/GamePlay2', 'assets/GamePlay3', 'assets/GamePlay4', 'assets/GamePlay5', 'assets/GamePlay6', 'assets/GamePlay7', 'assets/audio/ma_sfx', 'assets/audio/paint_sfx', 'assets/audio/join_sfx', 'assets/audio/trail_sfx', 'assets/audio/thaloub_sfx', 'assets/audio/ui', 'assets/games/join', 'assets/games/trail', 'assets/ui/path_cards', 'assets/ui/path_cards/home', 'assets/fonts'];
    for (final String d in dirs) {
      for (final FileSystemEntity e in Directory(d).listSync()) {
        final String name = e.uri.pathSegments.last;
        if (e is! File || name.startsWith('.') || name.endsWith('.html') || name.endsWith('.md')) {
          continue;
        }
        expect(byPath.containsKey(e.path), isTrue, reason: '${e.path} is bundled but not in the manifest');
      }
    }
    // Letters' recordings are phonemes; placeholders are marked as such.
    for (final LetterSpec l in ContentCatalog.fixture.letters.values) {
      expect(byPath[l.audio], isNotNull);
    }
    expect(byPath['assets/GamePlay1/LetterRA.m4a']!['type'], 'phoneme');
    expect(byPath['assets/audio/ui/placeholder_ui_pop.wav']!['approvalStatus'], 'placeholder');
    // Audio is owned by the project owner (2026-12-14); only recordings with
    // an open listening / vocabulary decision stay pending (checklist §3).
    const Set<String> openReview = <String>{
      'assets/GamePlay4/MaIntro08_SayIt.m4a',
      'assets/GamePlay4/MaFactory18_Goodbye.m4a',
      'assets/GamePlay5/Paint03_Explain.m4a',
      'assets/GamePlay2/LetterSA.m4a',
    };
    for (final Map<String, Object?> r in rows) {
      final String path = r['path']! as String;
      final bool audio = <String>{'voice', 'phoneme', 'sfx', 'music'}.contains(r['type']);
      if (!audio || r['approvalStatus'] == 'placeholder') {
        continue;
      }
      expect(r['approvalStatus'], openReview.contains(path) ? 'pending_review' : 'owned', reason: path);
    }
  });

  test('timing markers (PDF p27): measured from the recordings, and step 9 blends with them', () {
    // The original hand-tuned table and the measured markers agree within 10 ms.
    final TrailGame trail = TrailGame();
    for (final PaintLetter l in PaintLetter.builtIn) {
      final LetterSpec spec = ContentCatalog.fatha.letters[l.name]!;
      expect((spec.onsetMs / 1000 - TrailGame.voiced[l]!.$1).abs(), lessThan(.01), reason: '${l.name} onset');
      expect((spec.offsetMs / 1000 - TrailGame.voiced[l]!.$2).abs(), lessThan(.01), reason: '${l.name} offset');
      expect(trail.voicedOf(l), (spec.onsetMs / 1000, spec.offsetMs / 1000), reason: 'the engine reads the pack markers');
      expect(spec.audioMs, 1046);
    }
    // A fixture letter brings its own markers: no engine table needed.
    final TrailGame fixture = TrailGame(pack: ContentCatalog.fixture);
    final LetterSpec kaf = ContentCatalog.fixture.letters['kaf']!;
    expect(kaf.offsetMs, greaterThan(kaf.onsetMs));
    expect(fixture.voicedOf(PaintLetter.byName('kaf')), (kaf.onsetMs / 1000, kaf.offsetMs / 1000));
  });

  test('Arabic joining types follow Unicode (non-joiners ا د ذ ر ز و)', () {
    for (final String g in <String>['اَ', 'دَ', 'ذَ', 'رَ', 'زَ', 'وَ']) {
      expect(ArabicJoining.joinsNext(g), isFalse, reason: g);
      expect(ArabicJoining.joinsPrevious(g), isTrue, reason: g);
    }
    for (final String g in <String>['سَ', 'مَ', 'كَ', 'شَ', 'يَ', 'فَ', 'عَ', 'قَ', 'لَ']) {
      expect(ArabicJoining.joinsNext(g), isTrue, reason: g);
    }
    expect(ArabicJoining.connects('سَ', 'مَ'), isTrue);
    expect(ArabicJoining.connects('رَ', 'سَ'), isFalse);
    expect(ArabicJoining.connects('دَ', 'فَ'), isFalse);
    expect(ArabicJoining.connects('وَ', 'قَ'), isFalse);
    expect(isLetterWithFatha('رَ'), isTrue);
    expect(isLetterWithFatha('ﺭَ'), isFalse);
    expect(hasPresentationForms('رَسَمَ'), isFalse);
    expect(hasPresentationForms('ﺭﺳﻢ'), isTrue);
  });
}

Map<String, Object?> _body() {
  final Object? decoded = jsonDecode(fathaPackSource);
  final Map<String, Object?> map = (decoded! as Map).map((Object? k, Object? v) => MapEntry<String, Object?>('$k', v));
  map.remove('checksum');
  return map;
}

String _signed(Map<String, Object?> body) {
  final String sum = sha256.convert(utf8.encode(canonicalJson(body))).toString();
  return jsonEncode(<String, Object?>{...body, 'checksum': sum});
}
