import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/qa_config.dart';
import '../../core/localization/path_strings.dart';

enum PathStepKind { clip, game }

enum PathGameIcon { run, balloon, basket, three, join, trail }

enum PathColourKey { ra, sa, ma, mix, sw, tr }

enum PathSceneKind {
  listenRa,
  playRa,
  listenSa,
  playSa,
  listenMa,
  playMa,
  mix,
  join,
  trail,
}

/// One node colour triple from the HTML `COL` map: [c1, c2, edge].
class PathNodePalette {
  const PathNodePalette(this.c1, this.c2, this.edge);

  final Color c1;
  final Color c2;
  final Color edge;

  static const Map<PathColourKey, PathNodePalette> all =
      <PathColourKey, PathNodePalette>{
    PathColourKey.ra: PathNodePalette(
      Color(0xFFB38AFF),
      Color(0xFF6B2FD6),
      Color(0xFF4B1FA8),
    ),
    PathColourKey.sa: PathNodePalette(
      Color(0xFF58E6B2),
      Color(0xFF0E8F62),
      Color(0xFF0B6B49),
    ),
    PathColourKey.ma: PathNodePalette(
      Color(0xFFFFC27A),
      Color(0xFFE56F0C),
      Color(0xFFB04F00),
    ),
    PathColourKey.mix: PathNodePalette(
      Color(0xFF8B5CF6),
      Color(0xFF3A1C99),
      Color(0xFF2A1470),
    ),
    PathColourKey.sw: PathNodePalette(
      Color(0xFF13A777),
      Color(0xFFF5871F),
      Color(0xFF8A4A00),
    ),
    PathColourKey.tr: PathNodePalette(
      Color(0xFF7B3FE4),
      Color(0xFFF5871F),
      Color(0xFF4B1FA8),
    ),
  };
}

/// Independent step row — PathRunner will load these from JSON later.
class PathStepData {
  const PathStepData({
    required this.id,
    required this.kind,
    required this.colour,
    required this.irisWord,
    required this.title,
    required this.footer,
    required this.scene,
    required this.artAsset,
    this.letter,
    this.icon,
  });

  final int id;
  final PathStepKind kind;
  final PathColourKey colour;
  final String irisWord;
  final String title;
  final String footer;
  final PathSceneKind scene;
  /// Illustrated card background (Lingokids-style rail art).
  final String artAsset;
  final String? letter;
  final PathGameIcon? icon;

  PathNodePalette get palette => PathNodePalette.all[colour]!;
}

/// FTH-01 رَسَمَ 9 steps + painting end point (HTML `STEPS` / `P`).
abstract final class RasamaPath {
  static const int stepCount = 9;

  static const String _artDir = 'assets/ui/path_cards';

  static const List<PathStepData> steps = <PathStepData>[
    PathStepData(
      id: 1,
      kind: PathStepKind.clip,
      letter: PathStrings.letterRa,
      colour: PathColourKey.ra,
      irisWord: PathStrings.letterRa,
      title: PathStrings.titleListenRa,
      footer: PathStrings.footListenRa,
      scene: PathSceneKind.listenRa,
      artAsset: '$_artDir/step_01_listen_ra.png',
    ),
    PathStepData(
      id: 2,
      kind: PathStepKind.game,
      icon: PathGameIcon.run,
      colour: PathColourKey.ra,
      irisWord: PathStrings.letterRa,
      title: PathStrings.titlePlayRa,
      footer: PathStrings.footPlayRa,
      scene: PathSceneKind.playRa,
      artAsset: '$_artDir/step_02_play_ra.png',
    ),
    PathStepData(
      id: 3,
      kind: PathStepKind.clip,
      letter: PathStrings.letterSin,
      colour: PathColourKey.sa,
      irisWord: PathStrings.letterSin,
      title: PathStrings.titleListenSa,
      footer: PathStrings.footListenSa,
      scene: PathSceneKind.listenSa,
      artAsset: '$_artDir/step_03_listen_sa.png',
    ),
    PathStepData(
      id: 4,
      kind: PathStepKind.game,
      icon: PathGameIcon.balloon,
      colour: PathColourKey.sa,
      irisWord: PathStrings.letterSin,
      title: PathStrings.titlePlaySa,
      footer: PathStrings.footPlaySa,
      scene: PathSceneKind.playSa,
      artAsset: '$_artDir/step_04_play_sa.png',
    ),
    PathStepData(
      id: 5,
      kind: PathStepKind.clip,
      letter: PathStrings.letterMim,
      colour: PathColourKey.ma,
      irisWord: PathStrings.letterMim,
      title: PathStrings.titleListenMa,
      footer: PathStrings.footListenMa,
      scene: PathSceneKind.listenMa,
      artAsset: '$_artDir/step_05_listen_ma.png',
    ),
    PathStepData(
      id: 6,
      kind: PathStepKind.game,
      icon: PathGameIcon.basket,
      colour: PathColourKey.ma,
      irisWord: PathStrings.letterMim,
      title: PathStrings.titlePlayMa,
      footer: PathStrings.footPlayMa,
      scene: PathSceneKind.playMa,
      artAsset: '$_artDir/step_06_play_ma.png',
    ),
    PathStepData(
      id: 7,
      kind: PathStepKind.game,
      icon: PathGameIcon.three,
      colour: PathColourKey.mix,
      irisWord: PathStrings.lettersAll,
      title: PathStrings.titleMix,
      footer: PathStrings.footMix,
      scene: PathSceneKind.mix,
      artAsset: '$_artDir/step_07_mix.png',
    ),
    PathStepData(
      id: 8,
      kind: PathStepKind.game,
      icon: PathGameIcon.join,
      colour: PathColourKey.sw,
      irisWord: PathStrings.wordRasama,
      title: PathStrings.titleJoin,
      footer: PathStrings.footJoin,
      scene: PathSceneKind.join,
      artAsset: '$_artDir/step_08_join.png',
    ),
    PathStepData(
      id: 9,
      kind: PathStepKind.game,
      icon: PathGameIcon.trail,
      colour: PathColourKey.tr,
      irisWord: PathStrings.wordRasama,
      title: PathStrings.titleTrail,
      footer: PathStrings.footTrail,
      scene: PathSceneKind.trail,
      artAsset: '$_artDir/step_09_trail.png',
    ),
  ];

  /// Node centres in stage space (index 0..8) + painting end (index 9).
  static List<Offset> positions() {
    final List<Offset> pts = <Offset>[
      for (int i = 0; i < stepCount; i++)
        Offset(1190 - 95.0 * i, 450 + 26 * math.sin(i * 1.15 + 0.6)),
      const Offset(360, 430),
    ];
    return pts;
  }

  /// Painting region unlock thresholds (HTML `REG`).
  static const int unlockRa = 2;
  static const int unlockSa = 4;
  static const int unlockMa = 6;

  /// Every path card tappable out of order — QA only: off by default
  /// (`--dart-define=QA_UNLOCK_ALL=1` turns it on) and impossible in
  /// release builds (see [QaConfig]).
  static bool get unlockAllCards => QaConfig.unlockAllCards;
}
