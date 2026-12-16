import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/engines/clip/ra_clip_game.dart';
import 'package:osratouna_fatha/features/ra_run/ra_run_config.dart';

void main() {
  test('buildRaLevel matches spawn counts and first orb', () {
    final List<RaRunObj> level = buildRaLevel();
    expect(level.where((RaRunObj o) => o.kind == RaRunObjKind.orb).length, 3);
    // M2-F: paper section has paperArcCount arcs (was 5×5=25 in HTML / earlier).
    expect(
      level.where((RaRunObj o) => o.kind == RaRunObjKind.coin).length,
      RaRunConfig.paperArcCount * RaRunConfig.coinsPerPaperArc,
    );
    expect(RaRunConfig.paperArcCount, 2);
    expect(level.first.kind, RaRunObjKind.sign);
    expect(level.first.text, 'ابدأ');
    final RaRunObj firstOrb =
        level.firstWhere((RaRunObj o) => o.kind == RaRunObjKind.orb);
    expect(firstOrb.w, 5000);
  });

  test('paper section exposes exactly two coin arcs', () {
    final List<RaRunObj> coins = buildRaLevel()
        .where((RaRunObj o) => o.kind == RaRunObjKind.coin)
        .toList();
    expect(coins.length, 10);
    // Coins only from arcs at 6775 and 8675 — not 7900 / 9700 / 10375.
    expect(
      coins.every((RaRunObj o) {
        final bool a = o.w >= 6775 && o.w <= 6775 + 4 * 62;
        final bool b = o.w >= 8675 && o.w <= 8675 + 4 * 62;
        return a || b;
      }),
      isTrue,
    );
    expect(coins.where((RaRunObj o) => o.w >= 7900 && o.w < 8200), isEmpty);
    expect(coins.where((RaRunObj o) => o.w >= 9700 && o.w < 10000), isEmpty);
    expect(coins.where((RaRunObj o) => o.w >= 10375 && o.w < 10700), isEmpty);
  });

  test('RaRunConfig mirrors HTML CFG', () {
    expect(RaRunConfig.quota, 3);
    expect(RaRunConfig.speed, 340);
    expect(RaRunConfig.groundY, 590);
    expect(RaRunConfig.foxX, 930);
    expect(RaRunConfig.dir, -1);
    expect(RaRunConfig.jumpV, 1150);
    expect(RaRunConfig.jumpG, 2500);
    expect(RaRunConfig.paperW0, 6100);
    expect(RaRunConfig.paperW1, 11600);
    expect(RaRunConfig.paperArcCount, 2);
    expect(RaRunConfig.coinsPerPaperArc, 5);
    // HTML RIBC
    expect(RaRunConfig.ribColors.map((c) => c.toARGB32()).toList(), <int>[
      0xFFFFC93C,
      0xFFFF5470,
      0xFFB38AFF,
      0xFF7B3FE4,
    ]);
  });

  test('clip shot boundaries match HTML CUTS', () {
    final RaClipGame g = RaClipGame();
    expect(g.shotOf(0), 1);
    expect(g.shotOf(4.9), 1);
    expect(g.shotOf(5.0), 2);
    expect(g.shotOf(8.2), 3);
    expect(g.shotOf(11.6), 4);
  });

  test('arNum uses Arabic-Indic digits', () {
    expect(arNum(3), '٣');
    expect(arNum(12), '١٢');
  });
}
