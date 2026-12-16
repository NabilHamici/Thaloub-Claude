import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import 'pack_sources.dart';

/// A content pack could not be loaded. The child's progress is untouched:
/// the failure happens before a game is constructed.
class ContentPackException implements Exception {
  ContentPackException(this.message);
  final String message;

  @override
  String toString() => 'ContentPackException: $message';
}

/// PDF engine ids (p5, p9–13, p23). G03 and G04 are designed, not part of
/// this build, and a pack that names them is rejected.
abstract final class EngineIds {
  static const String popCatch = 'pop_catch';
  static const String thaloobRun = 'thaloob_run';
  static const String waslMagic = 'wasl_magic';
  static const String soundTrail = 'sound_trail';

  static const List<String> all = <String>[popCatch, thaloobRun, waslMagic, soundTrail];

  static bool supports(String id) => all.contains(id);
}

/// One activity inside a pack: which engine, which skin, and the spec that
/// engine reads. Gameplay code does not own these values.
class ContentActivity {
  ContentActivity({
    required this.packId,
    required this.contentVersion,
    required this.id,
    required this.engineId,
    required this.skin,
    required this.raw,
    this.skinTint,
    this.letters = const <String, LetterSpec>{},
  });

  final String packId;
  final String contentVersion;
  final String id;
  final String engineId;
  final String skin;
  final Map<String, Object?> raw;

  /// The skin's placeholder tint (null = the original scene art).
  final int? skinTint;

  /// The pack's letter table, for engines that resolve letter ids.
  final Map<String, LetterSpec> letters;

  String get mode => raw['mode'] as String? ?? '';

  String requireString(String key) {
    final Object? v = raw[key];
    if (v is! String || v.isEmpty) {
      throw ContentPackException('$id.$key must be a non-empty string');
    }
    return v;
  }

  int requireInt(String key) {
    final Object? v = raw[key];
    if (v is! int) {
      throw ContentPackException('$id.$key must be an integer');
    }
    return v;
  }

  List<Map<String, Object?>> get rounds {
    final Object? v = raw['rounds'];
    if (v is! List || v.isEmpty) {
      throw ContentPackException('$id.rounds must be a non-empty list');
    }
    return <Map<String, Object?>>[
      for (final Object? row in v)
        if (row is Map)
          row.map((Object? k, Object? val) => MapEntry<String, Object?>('$k', val))
        else
          throw ContentPackException('$id.rounds entries must be objects'),
    ];
  }

  List<String> stringList(String key) {
    final Object? v = raw[key];
    if (v is! List || v.isEmpty || v.any((Object? e) => e is! String || (e).isEmpty)) {
      throw ContentPackException('$id.$key must be a list of strings');
    }
    return <String>[for (final Object? e in v) e! as String];
  }

  Map<String, String> get audio {
    final Object? v = raw['audio'];
    if (v is! Map) {
      throw ContentPackException('$id.audio must be an object');
    }
    final Map<String, String> out = <String, String>{};
    for (final MapEntry<Object?, Object?> e in v.entries) {
      if (e.key is! String || e.value is! String) {
        throw ContentPackException('$id.audio entries must be strings');
      }
      out[e.key! as String] = e.value! as String;
    }
    return out;
  }
}

/// One letter a pack defines (PDF p25 `newLetters`, p26 DATA-01: a fixture
/// may use other letters). [glyph] is logical Unicode: one Arabic base
/// letter followed by a fatha (U+064E), never a presentation form.
class LetterSpec {
  const LetterSpec({required this.id, required this.glyph, required this.color, required this.deep, required this.audio, required this.audioMs, required this.onsetMs, required this.offsetMs});

  final String id;
  final String glyph;

  /// `0xFFRRGGBB`.
  final int color, deep;

  /// Path of the letter's recording; listed in the pack's [ContentPack.assets].
  final String audio;
  final int audioMs;

  /// Timing markers of the recording (PDF p27): where the voice starts and
  /// ends, measured from the file by the generator (not hand-entered).
  final int onsetMs, offsetMs;
}

/// A visual skin (PDF p9: skin comes from data; p26 placeholder colours).
/// [tint] is null for the original scene art, or a placeholder colour that
/// the engine lays over its scene.
class SkinSpec {
  const SkinSpec({required this.id, this.tint});
  final String id;
  final int? tint;
}

/// The adventure's target word (PDF p25 `word`), as letter ids.
class WordSpec {
  const WordSpec({required this.itemId, required this.text, required this.letters});
  final String itemId;
  final String text;
  final List<String> letters;
}

/// A reserved transfer word (PDF p28 §11.3): a real word from mastered
/// letters and vowels only, prepared by an Arabic specialist, never shown
/// or heard in the session before it is probed. Only words with a recorded
/// approval may enter a pack.
class TransferWord {
  const TransferWord({required this.itemId, required this.text, required this.approvedBy, required this.approvedAt});
  final String itemId;
  final String text;
  final String approvedBy;
  final String approvedAt;
}

/// A versioned content pack (PDF p25–26, CONTENT-01).
class ContentPack {
  ContentPack._({
    required this.format,
    required this.id,
    required this.contentVersion,
    required this.adventureId,
    required this.checksum,
    required this.word,
    required this.letters,
    required this.skins,
    required this.assets,
    required this.assetManifest,
    required this.activities,
    required this.transferWords,
  });

  /// Pack format 2 (Stage 6): letters, skins, word and asset manifest.
  static const int currentFormat = 2;

  final int format;
  final String id;
  final String contentVersion;
  final String adventureId;
  final String checksum;
  final WordSpec word;
  final Map<String, LetterSpec> letters;
  final Map<String, SkinSpec> skins;

  /// Files the pack's teaching depends on directly (letter recordings),
  /// with their sha256.
  final List<({String path, String sha256})> assets;

  /// The full asset manifest of the build (PDF p26 AssetManifest), by
  /// reference: its path and sha256 are covered by this pack's checksum.
  final ({String path, String sha256}) assetManifest;
  final Map<String, ContentActivity> activities;

  /// The specialist-approved transfer bank (PDF p28). Empty until the
  /// specialist supplies it: the transfer probe stays unavailable.
  final List<TransferWord> transferWords;

  /// Engine ids this pack actually configures.
  Set<String> get engineIds => activities.values.map((ContentActivity a) => a.engineId).toSet();

  ContentActivity require(String activityId) {
    final ContentActivity? a = activities[activityId];
    if (a == null) {
      throw ContentPackException('pack $id has no activity $activityId');
    }
    return a;
  }

  SkinSpec skinOf(ContentActivity a) => skins[a.skin]!;

  /// Parses [source] and checks the document checksum. Throws
  /// [ContentPackException] and returns nothing when the pack is invalid.
  static ContentPack parse(String source) {
    final Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException {
      throw ContentPackException('pack is not JSON');
    }
    if (decoded is! Map) {
      throw ContentPackException('pack must be a JSON object');
    }
    final Map<String, Object?> map = decoded.map((Object? k, Object? v) => MapEntry<String, Object?>('$k', v));
    const Set<String> allowed = <String>{'format', 'id', 'contentVersion', 'adventureId', 'word', 'letters', 'skins', 'assets', 'assetManifest', 'activities', 'transferWords', 'checksum'};
    final Set<String> extra = map.keys.toSet().difference(allowed);
    if (extra.isNotEmpty) {
      throw ContentPackException('unsupported pack fields: ${extra.join(', ')}');
    }
    final Object? checksum = map.remove('checksum');
    if (checksum is! String || checksum.length != 64) {
      throw ContentPackException('checksum must be a sha256 hex string');
    }
    final String actual = sha256.convert(utf8.encode(canonicalJson(map))).toString();
    if (actual != checksum) {
      throw ContentPackException('checksum does not match the pack body');
    }
    final Object? format = map['format'];
    if (format != currentFormat) {
      throw ContentPackException('unsupported pack format: $format');
    }
    final String id = _string(map, 'id');
    final String version = _string(map, 'contentVersion');
    if (!RegExp(r'^[a-z][a-z0-9]*_\d+\.\d+\.\d+$').hasMatch(version)) {
      throw ContentPackException('contentVersion must look like name_1.2.3');
    }
    final String adventureId = _string(map, 'adventureId');
    final List<({String path, String sha256})> assets = _assets(map['assets']);
    final Set<String> known = <String>{for (final ({String path, String sha256}) a in assets) a.path};
    final Map<String, LetterSpec> letters = _letters(map['letters'], known);
    final Map<String, SkinSpec> skins = _skins(map['skins']);
    final WordSpec word = _word(map['word'], letters);
    final ({String path, String sha256}) manifest = _manifestRef(map['assetManifest']);
    final Map<String, ContentActivity> activities = _activities(
      map['activities'],
      packId: id,
      contentVersion: version,
      letters: letters,
      skins: skins,
      word: word,
    );
    final List<TransferWord> transfer = _transferWords(map['transferWords'], letters, word);
    return ContentPack._(
      format: currentFormat,
      id: id,
      contentVersion: version,
      adventureId: adventureId,
      checksum: checksum,
      word: word,
      letters: letters,
      skins: skins,
      assets: assets,
      assetManifest: manifest,
      activities: activities,
      transferWords: transfer,
    );
  }

  /// Checks every declared asset's bytes against the pack, and the asset
  /// manifest file against its reference. [root] is the project directory
  /// in tests. A mismatch throws; nothing is applied.
  void verifyFiles(Directory root) {
    for (final ({String path, String sha256}) asset in <({String path, String sha256})>[...assets, assetManifest]) {
      final File file = File('${root.path}/${asset.path}');
      if (!file.existsSync()) {
        throw ContentPackException('missing asset ${asset.path}');
      }
      final String got = sha256.convert(file.readAsBytesSync()).toString();
      if (got != asset.sha256) {
        throw ContentPackException('asset checksum mismatch for ${asset.path}');
      }
    }
  }
}

/// The two packs the engines can load. [fatha] is the shipped journey.
/// [fixture] is the second pack (DATA-01): same engines, different content.
abstract final class ContentCatalog {
  static final ContentPack fatha = ContentPack.parse(fathaPackSource);
  static final ContentPack fixture = ContentPack.parse(fixturePackSource);
}

String _string(Map<String, Object?> map, String key) {
  final Object? v = map[key];
  if (v is! String || v.isEmpty) {
    throw ContentPackException('$key must be a non-empty string');
  }
  return v;
}

Map<String, Object?> _obj(Object? row, String what) {
  if (row is! Map) {
    throw ContentPackException('$what must be an object');
  }
  return row.map((Object? k, Object? v) => MapEntry<String, Object?>('$k', v));
}

final RegExp _idPattern = RegExp(r'^[a-z][a-z0-9_]*$');
final RegExp _colourPattern = RegExp(r'^#[0-9A-Fa-f]{6}$');

int _colour(Object? v, String what) {
  if (v is! String || !_colourPattern.hasMatch(v)) {
    throw ContentPackException('$what must be a #RRGGBB colour');
  }
  return 0xFF000000 | int.parse(v.substring(1), radix: 16);
}

/// True for one Arabic base letter (U+0621–U+064A) followed by a fatha:
/// logical Unicode, no presentation forms (PDF p13, p22).
bool isLetterWithFatha(String glyph) {
  final List<int> r = glyph.runes.toList();
  return r.length == 2 && r[0] >= 0x0621 && r[0] <= 0x064A && r[1] == 0x064E;
}

/// True when [text] contains Arabic presentation forms (U+FB50–U+FDFF,
/// U+FE70–U+FEFF), which the PDF forbids as a source (p13, p22).
bool hasPresentationForms(String text) => text.runes.any((int c) => (c >= 0xFB50 && c <= 0xFDFF) || (c >= 0xFE70 && c <= 0xFEFF));

List<({String path, String sha256})> _assets(Object? raw) {
  if (raw is! List || raw.isEmpty) {
    throw ContentPackException('assets must be a non-empty list');
  }
  final List<({String path, String sha256})> out = <({String path, String sha256})>[];
  final Set<String> seen = <String>{};
  for (final Object? row in raw) {
    final Map<String, Object?> m = _obj(row, 'asset entries');
    if (!m.keys.toSet().containsAll(<String>{'path', 'sha256'}) || m.length != 2) {
      throw ContentPackException('asset entries must be path and sha256 only');
    }
    final Object? path = m['path'];
    final Object? hash = m['sha256'];
    if (path is! String || !path.startsWith('assets/') || hash is! String || hash.length != 64) {
      throw ContentPackException('asset path or sha256 is invalid');
    }
    if (!seen.add(path)) {
      throw ContentPackException('duplicate asset $path');
    }
    out.add((path: path, sha256: hash));
  }
  return out;
}

({String path, String sha256}) _manifestRef(Object? raw) {
  final Map<String, Object?> m = _obj(raw, 'assetManifest');
  final Object? path = m['path'];
  final Object? hash = m['sha256'];
  if (m.length != 2 || path is! String || !path.startsWith('assets/content/') || !path.endsWith('.json') || hash is! String || hash.length != 64) {
    throw ContentPackException('assetManifest must be a path under assets/content/ and a sha256');
  }
  return (path: path, sha256: hash);
}

Map<String, LetterSpec> _letters(Object? raw, Set<String> knownAssets) {
  if (raw is! List || raw.isEmpty) {
    throw ContentPackException('letters must be a non-empty list');
  }
  final Map<String, LetterSpec> out = <String, LetterSpec>{};
  for (final Object? row in raw) {
    final Map<String, Object?> m = _obj(row, 'letters');
    _only(m, <String>{'id', 'glyph', 'color', 'deep', 'audio', 'audioMs', 'onsetMs', 'offsetMs'});
    final Object? id = m['id'];
    final Object? glyph = m['glyph'];
    final Object? audio = m['audio'];
    final Object? ms = m['audioMs'];
    if (id is! String || !_idPattern.hasMatch(id)) {
      throw ContentPackException('letter id is invalid: $id');
    }
    if (glyph is! String || !isLetterWithFatha(glyph)) {
      throw ContentPackException('letter $id glyph must be one Arabic letter with a fatha (logical Unicode)');
    }
    if (audio is! String || !knownAssets.contains(audio)) {
      throw ContentPackException('letter $id audio must be a listed asset');
    }
    if (ms is! int || ms < 100 || ms > 10000) {
      throw ContentPackException('letter $id audioMs is out of range');
    }
    if (out.containsKey(id) || out.values.any((LetterSpec l) => l.glyph == glyph)) {
      throw ContentPackException('duplicate letter $id');
    }
    final Object? on = m['onsetMs'], off = m['offsetMs'];
    if (on is! int || off is! int || on < 0 || off <= on || off > ms) {
      throw ContentPackException('letter $id timing markers must satisfy 0 ≤ onset < offset ≤ audioMs');
    }
    out[id] = LetterSpec(id: id, glyph: glyph, color: _colour(m['color'], '$id.color'), deep: _colour(m['deep'], '$id.deep'), audio: audio, audioMs: ms, onsetMs: on, offsetMs: off);
  }
  return out;
}

Map<String, SkinSpec> _skins(Object? raw) {
  if (raw is! List || raw.isEmpty) {
    throw ContentPackException('skins must be a non-empty list');
  }
  final Map<String, SkinSpec> out = <String, SkinSpec>{};
  for (final Object? row in raw) {
    final Map<String, Object?> m = _obj(row, 'skins');
    _only(m, <String>{'id', 'tint'});
    final Object? id = m['id'];
    if (id is! String || !_idPattern.hasMatch(id) || out.containsKey(id)) {
      throw ContentPackException('skin id is invalid or repeated: $id');
    }
    out[id] = SkinSpec(id: id, tint: m['tint'] == null ? null : _colour(m['tint'], '$id.tint'));
  }
  return out;
}

List<TransferWord> _transferWords(Object? raw, Map<String, LetterSpec> letters, WordSpec word) {
  if (raw is! List) {
    throw ContentPackException('transferWords must be a list (empty until a specialist approves words)');
  }
  final Set<int> known = <int>{for (final LetterSpec l in letters.values) l.glyph.runes.first};
  final List<TransferWord> out = <TransferWord>[];
  for (final Object? row in raw) {
    final Map<String, Object?> m = _obj(row, 'transferWords');
    _only(m, <String>{'itemId', 'text', 'approvedBy', 'approvedAt'});
    final Object? itemId = m['itemId'], text = m['text'], by = m['approvedBy'], at = m['approvedAt'];
    if (itemId is! String || !_idPattern.hasMatch(itemId) || text is! String || text.isEmpty || by is! String || by.trim().isEmpty || at is! String || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(at)) {
      throw ContentPackException('a transfer word needs itemId, text, approvedBy and approvedAt (YYYY-MM-DD)');
    }
    if (hasPresentationForms(text) || text == word.text) {
      throw ContentPackException('transfer word $itemId must be logical Unicode and not the adventure word');
    }
    // Only letters the pack teaches (p28: "mastered letters and vowels only").
    for (final int c in text.runes) {
      if (c >= 0x0621 && c <= 0x064A && !known.contains(c)) {
        throw ContentPackException('transfer word $itemId uses a letter the pack does not define');
      }
    }
    out.add(TransferWord(itemId: itemId, text: text, approvedBy: by, approvedAt: at));
  }
  return out;
}

WordSpec _word(Object? raw, Map<String, LetterSpec> letters) {
  final Map<String, Object?> m = _obj(raw, 'word');
  _only(m, <String>{'itemId', 'text', 'letters'});
  final Object? itemId = m['itemId'];
  final Object? text = m['text'];
  if (itemId is! String || !_idPattern.hasMatch(itemId)) {
    throw ContentPackException('word.itemId is invalid');
  }
  final List<String> ids = _letterRow('word', m['letters'], letters, min: 2, max: 6);
  // The word text is the logical Unicode of its letters, in reading order.
  if (text is! String || hasPresentationForms(text) || text != ids.map((String l) => letters[l]!.glyph).join()) {
    throw ContentPackException('word.text must be the logical Unicode of its letters');
  }
  return WordSpec(itemId: itemId, text: text, letters: ids);
}

Map<String, ContentActivity> _activities(
  Object? raw, {
  required String packId,
  required String contentVersion,
  required Map<String, LetterSpec> letters,
  required Map<String, SkinSpec> skins,
  required WordSpec word,
}) {
  if (raw is! List || raw.isEmpty) {
    throw ContentPackException('activities must be a non-empty list');
  }
  final Map<String, ContentActivity> out = <String, ContentActivity>{};
  for (final Object? row in raw) {
    final Map<String, Object?> m = _obj(row, 'activities');
    final Object? id = m['id'];
    final Object? engineId = m['engineId'];
    final Object? skin = m['skin'];
    if (id is! String || id.isEmpty || engineId is! String || skin is! String || skin.isEmpty) {
      throw ContentPackException('activity id, engineId and skin are required');
    }
    if (!EngineIds.supports(engineId)) {
      throw ContentPackException('unsupported engine $engineId');
    }
    if (!skins.containsKey(skin)) {
      throw ContentPackException('$id names an undefined skin $skin');
    }
    if (out.containsKey(id)) {
      throw ContentPackException('duplicate activity $id');
    }
    _validateActivity(id, engineId, m, letters, word);
    out[id] = ContentActivity(packId: packId, contentVersion: contentVersion, id: id, engineId: engineId, skin: skin, raw: m, skinTint: skins[skin]!.tint, letters: letters);
  }
  return out;
}

/// Cube kinds of the factory skin and the letter each one carries.
const Map<String, String> factoryCubes = <String, String>{'raCube': 'ra', 'saCube': 'sa', 'maCube': 'ma'};

/// Bubble counts per round of the paint activity. Bound to its recorded
/// stage lines («الآنَ… ثَلاثُ فُقاعات!» before round 3), so the engine fixes
/// the shape; the letters are free.
const List<int> paintChoiceSizes = <int>[2, 2, 3, 3, 3, 3];

/// Al-Wasl prompts in round order. Each is a recorded line; round 3's line
/// names the non-joining ر, round 5's builds the adventure word.
const List<String> joinPrompts = <String>['connect', 'connect', 'tryIt', 'choose', 'word'];
const List<int> joinSizes = <int>[2, 2, 2, 3, 3];

void _validateActivity(String id, String engineId, Map<String, Object?> m, Map<String, LetterSpec> letters, WordSpec word) {
  // PDF p3, p22, p25 `distractorPolicy: introduced_only`: a letter appears
  // as a distractor only once it has been introduced. Each activity that
  // offers distractors lists the letters introduced before it.
  List<String> introduced() {
    final List<String> l = _letterRow(id, m['introduced'], letters, min: 1, max: 12);
    if (l.toSet().length != l.length) {
      throw ContentPackException('$id.introduced repeats a letter');
    }
    return l;
  }

  void onlyIntroduced(Iterable<String> used, List<String> intro, String what) {
    for (final String l in used) {
      if (!intro.contains(l)) {
        throw ContentPackException('$id uses $l as $what before it is introduced');
      }
    }
  }

  switch (engineId) {
    case EngineIds.popCatch:
      final Object? mode = m['mode'];
      if (mode == 'count_targets') {
        // Lantern-rooftop skin: the hidden target is the سَ token its
        // recordings name; decoys are other introduced letters.
        _only(m, <String>{'id', 'engineId', 'skin', 'mode', 'introduced', 'rounds'});
        final List<String> intro = introduced();
        onlyIntroduced(<String>['sa'], intro, 'target');
        final List<Map<String, Object?>> rows = _roundMaps(id, m);
        if (rows.length > 3) {
          throw ContentPackException('$id has more rooftops than the skin draws (3)');
        }
        for (final Map<String, Object?> row in rows) {
          _only(row, <String>{'target', 'count', 'decoys'});
          _oneOf(id, row['target'], const <String>{'seen'}, 'target');
          _count(id, row['count'], 1, 5);
          final List<String> decoys = _letterRow(id, row['decoys'], letters, min: 0, max: 3);
          if (decoys.contains('sa')) {
            throw ContentPackException('$id decoy matches its target');
          }
          onlyIntroduced(decoys, intro, 'a decoy');
        }
      } else if (mode == 'decoy_stages') {
        // Letter-factory skin: one hall of مَ cubes (the second, fruit hall
        // was removed by VOCAB-01 and is no longer drawn).
        _only(m, <String>{'id', 'engineId', 'skin', 'mode', 'introduced', 'rounds'});
        final List<String> intro = introduced();
        final List<Map<String, Object?>> rows = _roundMaps(id, m);
        if (rows.length != 1) {
          throw ContentPackException('$id must have 1 stage');
        }
        final Map<String, Object?> row = rows.single;
        _only(row, <String>{'target', 'count', 'decoys'});
        _oneOf(id, row['target'], const <String>{'maCube'}, 'target');
        onlyIntroduced(<String>['ma'], intro, 'target');
        if (row['count'] != 3) {
          throw ContentPackException('$id count must be 3 (the cart holds three)');
        }
        final Object? decoys = row['decoys'];
        if (decoys is! List || decoys.isEmpty || decoys.toSet().length != decoys.length) {
          throw ContentPackException('$id decoys must be a non-empty list without repeats');
        }
        for (final Object? d in decoys) {
          _oneOf(id, d, factoryCubes.keys.toSet(), 'decoy');
          if (d == row['target']) {
            throw ContentPackException('$id decoy matches its target');
          }
          onlyIntroduced(<String>[factoryCubes[d]!], intro, 'a decoy');
        }
      } else if (mode == 'choice_rounds') {
        _only(m, <String>{'id', 'engineId', 'skin', 'mode', 'introduced', 'rounds'});
        final List<String> intro = introduced();
        final List<Map<String, Object?>> rows = _roundMaps(id, m);
        if (rows.length != paintChoiceSizes.length) {
          throw ContentPackException('$id must have ${paintChoiceSizes.length} rounds (one per painting region)');
        }
        String? previous;
        for (int i = 0; i < rows.length; i++) {
          final Map<String, Object?> row = rows[i];
          _only(row, <String>{'target', 'choices'});
          final String target = _letterRow(id, <Object?>[row['target']], letters, min: 1, max: 1).single;
          if (target == previous) {
            throw ContentPackException('$id asks $target twice in a row');
          }
          previous = target;
          final List<String> choices = _letterRow(id, row['choices'], letters, min: paintChoiceSizes[i], max: paintChoiceSizes[i]);
          if (choices.toSet().length != choices.length) {
            throw ContentPackException('$id round $i offers a letter twice');
          }
          if (!choices.contains(target)) {
            throw ContentPackException('$id round $i does not offer its target');
          }
          onlyIntroduced(choices, intro, 'a choice');
        }
      } else {
        throw ContentPackException('$id has unsupported pop_catch mode $mode');
      }
    case EngineIds.thaloobRun:
      _only(m, <String>{'id', 'engineId', 'skin', 'letter', 'quota', 'introduced', 'distractors'});
      final List<String> intro = introduced();
      final String letter = _letterRow(id, <Object?>[m['letter']], letters, min: 1, max: 1).single;
      onlyIntroduced(<String>[letter], intro, 'target');
      _count(id, m['quota'], 1, 3);
      final List<String> distractors = _letterRow(id, m['distractors'], letters, min: 0, max: 4);
      if (distractors.contains(letter) || distractors.toSet().length != distractors.length) {
        throw ContentPackException('$id distractors must be other letters, once each');
      }
      onlyIntroduced(distractors, intro, 'a distractor');
    case EngineIds.waslMagic:
      _only(m, <String>{'id', 'engineId', 'skin', 'rounds'});
      final List<Map<String, Object?>> rows = _roundMaps(id, m);
      if (rows.length != joinPrompts.length) {
        throw ContentPackException('$id must have ${joinPrompts.length} rounds');
      }
      for (int i = 0; i < rows.length; i++) {
        final Map<String, Object?> row = rows[i];
        _only(row, <String>{'letters', 'prompt'});
        if (row['prompt'] != joinPrompts[i]) {
          throw ContentPackException('$id round $i has an unsupported prompt');
        }
        final List<String> ls = _letterRow(id, row['letters'], letters, min: joinSizes[i], max: joinSizes[i]);
        if (joinPrompts[i] == 'tryIt' && ls.first != 'ra') {
          throw ContentPackException('$id tryIt round must start with ر (its recording names it)');
        }
        if (joinPrompts[i] == 'word' && ls.join(',') != word.letters.join(',')) {
          throw ContentPackException('$id word round must build the pack word ${word.itemId}');
        }
      }
    case EngineIds.soundTrail:
      _only(m, <String>{'id', 'engineId', 'skin', 'word', 'cards', 'audio', 'itemId'});
      final Object? itemId = m['itemId'];
      if (itemId != word.itemId) {
        throw ContentPackException('$id itemId must be the pack word ${word.itemId}');
      }
      final List<String> w = _letterRow(id, m['word'], letters, min: 3, max: 3);
      if (w.join(',') != word.letters.join(',')) {
        throw ContentPackException('$id word must be the pack word');
      }
      final Object? cards = m['cards'];
      if (cards is! List || cards.length != 3) {
        throw ContentPackException('$id must have 3 cards');
      }
      final Set<String> wordKey = w.toSet();
      final Set<String> seen = <String>{};
      for (final Object? card in cards) {
        final List<String> ls = _letterRow(id, card, letters, min: 3, max: 3);
        if (ls.toSet().length != ls.length || ls.toSet().difference(wordKey).isNotEmpty || wordKey.difference(ls.toSet()).isNotEmpty) {
          throw ContentPackException('$id cards must be rearrangements of the word');
        }
        if (!seen.add(ls.join())) {
          throw ContentPackException('$id has a repeated card');
        }
      }
      final Object? audio = m['audio'];
      if (audio is! Map || audio.length != wordKey.length) {
        throw ContentPackException('$id audio must name each letter of the word');
      }
      for (final String l in wordKey) {
        if (audio[l] != letters[l]!.audio) {
          throw ContentPackException('$id audio for $l is not that letter\'s recording');
        }
      }
    default:
      throw ContentPackException('unsupported engine $engineId');
  }
}

void _only(Map<String, Object?> m, Set<String> allowed) {
  final Set<String> extra = m.keys.toSet().difference(allowed);
  if (extra.isNotEmpty || !m.keys.toSet().containsAll(allowed)) {
    throw ContentPackException('unsupported configuration fields: ${m.keys.join(', ')}');
  }
}

void _oneOf(String id, Object? value, Set<String> allowed, String label) {
  if (value is! String || !allowed.contains(value)) {
    throw ContentPackException('$id has unsupported $label: $value');
  }
}

void _count(String id, Object? value, int min, int max) {
  if (value is! int || value < min || value > max) {
    throw ContentPackException('$id count is outside $min–$max');
  }
}

List<Map<String, Object?>> _roundMaps(String id, Map<String, Object?> m) {
  final Object? v = m['rounds'];
  if (v is! List || v.isEmpty) {
    throw ContentPackException('$id.rounds must be a non-empty list');
  }
  return <Map<String, Object?>>[for (final Object? row in v) _obj(row, '$id.rounds entries')];
}

/// A list of letter ids, each defined in the pack's `letters`.
List<String> _letterRow(String id, Object? raw, Map<String, LetterSpec> letters, {required int min, required int max}) {
  if (raw is! List || raw.length < min || raw.length > max) {
    throw ContentPackException('$id letter list must have $min–$max letters');
  }
  final List<String> out = <String>[];
  for (final Object? e in raw) {
    if (e is! String || !letters.containsKey(e)) {
      throw ContentPackException('$id uses an undefined letter: $e');
    }
    out.add(e);
  }
  return out;
}

/// Sorted-key JSON with no extra space. The pack checksum is the sha256 of
/// this form, with the checksum field removed. Python generation uses the
/// same rules.
String canonicalJson(Object? value) {
  if (value is Map) {
    final List<String> keys = value.keys.map((Object? k) => '$k').toList()..sort();
    return '{${keys.map((String k) => '${jsonEncode(k)}:${canonicalJson(value[k])}').join(',')}}';
  }
  if (value is List) {
    return '[${value.map(canonicalJson).join(',')}]';
  }
  if (value == null || value is num || value is String || value is bool) {
    return jsonEncode(value);
  }
  throw ContentPackException('cannot checksum a ${value.runtimeType}');
}
