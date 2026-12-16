import 'dart:ui' show Color;

import '../../data/content_pack/content_pack.dart';
import '../engine_registry.dart';
import '../paint/paint_voice.dart';
import '../sa_balloons/sa_balloons.dart';

/// Typed content for the engines whose letters live outside the game file.
///
/// Pop & Catch is one engine (ENG-G01) with three skins. Thaloob Run is
/// ENG-G02. Sound Trail is ENG-G06. Al-Wasl (ENG-G05) is decoded in the
/// join game because its round type lives there.
///
/// Letters come from the pack's `letters` table ([packLetter]): the three
/// FTH-01 letters resolve to the built-in [PaintLetter]s, a fixture's other
/// letters are created from their glyph, colours and recording (DATA-01).

typedef BalloonBound = ({ContentActivity activity, List<(TargetKind, int)> rounds, List<List<PaintLetter>> decoys});
typedef PaintBound = ({ContentActivity activity, List<(PaintLetter, List<PaintLetter>)> rounds});
typedef RunBound = ({ContentActivity activity, String letterId, String glyph, int quota, PaintLetter letter, List<PaintLetter> distractors});
typedef TrailBound = ({ContentActivity activity, List<PaintLetter> word, List<List<PaintLetter>> cards, String itemId});

abstract final class BalloonContent {
  static BalloonBound bind(ContentPack? pack) {
    final ContentActivity activity = EngineRegistry.open(pack ?? ContentCatalog.fatha, 'sa_balloons', engineId: EngineIds.popCatch);
    return (
      activity: activity,
      rounds: <(TargetKind, int)>[
        for (final Map<String, Object?> row in activity.rounds) (TargetKind.values.byName(row['target']! as String), row['count']! as int),
      ],
      decoys: <List<PaintLetter>>[
        for (final Map<String, Object?> row in activity.rounds) <PaintLetter>[for (final Object? name in row['decoys']! as List) packLetter(activity, name)],
      ],
    );
  }
}

abstract final class PaintContent {
  static PaintBound bind(ContentPack? pack) {
    final ContentActivity activity = EngineRegistry.open(pack ?? ContentCatalog.fatha, 'paint', engineId: EngineIds.popCatch);
    return (
      activity: activity,
      rounds: <(PaintLetter, List<PaintLetter>)>[
        for (final Map<String, Object?> row in activity.rounds)
          (
            packLetter(activity, row['target']),
            <PaintLetter>[for (final Object? name in row['choices']! as List) packLetter(activity, name)],
          ),
      ],
    );
  }
}

abstract final class RunContent {
  static RunBound bind(ContentPack? pack) {
    final ContentActivity activity = EngineRegistry.open(pack ?? ContentCatalog.fatha, 'ra_run', engineId: EngineIds.thaloobRun);
    final PaintLetter letter = packLetter(activity, activity.raw['letter']);
    return (
      activity: activity,
      letterId: letter.name,
      glyph: letter.glyph,
      quota: activity.raw['quota']! as int,
      letter: letter,
      distractors: <PaintLetter>[for (final Object? name in activity.raw['distractors']! as List) packLetter(activity, name)],
    );
  }
}

abstract final class TrailContent {
  static TrailBound bind(ContentPack? pack) {
    final ContentActivity activity = EngineRegistry.open(pack ?? ContentCatalog.fatha, 'trail', engineId: EngineIds.soundTrail);
    List<PaintLetter> letters(Object? raw) => <PaintLetter>[for (final Object? name in raw! as List) packLetter(activity, name)];
    return (
      activity: activity,
      word: letters(activity.raw['word']),
      cards: <List<PaintLetter>>[for (final Object? card in activity.raw['cards']! as List) letters(card)],
      itemId: activity.raw['itemId']! as String,
    );
  }
}

/// The letter [name] as the activity's pack defines it.
PaintLetter packLetter(ContentActivity activity, Object? name) {
  if (name is! String) {
    throw ContentPackException('letter id is missing');
  }
  final LetterSpec? spec = activity.letters[name];
  if (spec == null) {
    throw ContentPackException('unsupported letter $name');
  }
  return PaintLetter.define(
    name: spec.id,
    glyph: spec.glyph,
    audioPath: spec.audio,
    audioMs: spec.audioMs,
    color: Color(spec.color),
    deep: Color(spec.deep),
  );
}
