import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:osratouna_fatha/app/app.dart';
import 'package:osratouna_fatha/app/widgets/design_stage.dart';
import 'package:osratouna_fatha/character/thaloob/thaloob_stage.dart';
import 'package:osratouna_fatha/character/thaloob/thaloob_view.dart';
import 'package:osratouna_fatha/features/home/widgets/home_world.dart';
import 'package:osratouna_fatha/features/home/home_screen.dart';

void main() {
  testWidgets('diag', (tester) async {
    tester.view.physicalSize = const Size(844, 390);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(left: 59, right: 59);
    await tester.pumpWidget(const OsratounaApp(home: HomeScreen(forceReduceMotion: true)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final canvas = DesignStage.canvasFor(const Size(844, 390));
    final scale = 390 / canvas.height;
    final safe = 59 / scale;
    final zoneW = ThaloobStage.zoneWidth(stageHeight: canvas.height, safeLeft: safe);
    final fox = tester.getRect(find.byType(ThaloobView));
    final pool = tester.getRect(find.byType(ThaloubLaunchPad));
    print('canvas=$canvas scale=$scale safeDesign=$safe zoneW=$zoneW zoneRightScreen=${zoneW*scale}');
    print('fox=$fox');
    print('pool=$pool');
    print('fox.center=${fox.center} pool.center=${pool.center}');
  });
}
