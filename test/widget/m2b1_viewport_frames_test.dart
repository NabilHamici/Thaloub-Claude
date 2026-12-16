import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:osratouna_fatha/engines/clip/ra_clip_game.dart';
import 'package:osratouna_fatha/features/ra_run/ra_clip_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<RaClipGame> pumpClip(
    WidgetTester tester,
    Size logical, {
    double padL = 0,
    double padR = 0,
  }) async {
    tester.view.physicalSize = Size(logical.width * 3, logical.height * 3);
    tester.view.devicePixelRatio = 3;
    tester.view.padding = FakeViewPadding(left: padL * 3, right: padR * 3);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);

    await tester.pumpWidget(
      const MaterialApp(home: RaClipScreen(reduceMotion: true)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('هَيّا نَبْدَأ'), findsNothing);
    expect(find.byType(GameWidget<RaClipGame>), findsOneWidget);

    final GameWidget<RaClipGame> gw =
        tester.widget(find.byType(GameWidget<RaClipGame>));
    final RaClipGame game = gw.game!;
    expect(game.started, isTrue);
    return game;
  }

  testWidgets('auto-starts on wide iPhone landscape with side insets', (
    WidgetTester tester,
  ) async {
    final RaClipGame game = await pumpClip(
      tester,
      const Size(874, 402),
      padL: 59,
      padR: 59,
    );
    game.seek(0.5);
    await tester.pump();
    expect(game.shotOf(game.clipT), 1);
    game.seek(5.4);
    expect(game.shotOf(game.clipT), 2);
    game.seek(9.5);
    expect(game.shotOf(game.clipT), 3);
    game.seek(14.4);
    expect(game.shotOf(game.clipT), 4);
  });

  testWidgets('auto-starts on short 16:9 landscape', (WidgetTester tester) async {
    final RaClipGame game = await pumpClip(tester, const Size(640, 360));
    expect(game.started, isTrue);
    expect(game.canvasSize.x, greaterThan(0));
  });
}
