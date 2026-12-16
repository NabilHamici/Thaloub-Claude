import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:osratouna_fatha/engines/clip/ra_clip_game.dart';
import 'package:osratouna_fatha/engines/thaloob_run/thaloob_run_game.dart';
import 'package:osratouna_fatha/features/ra_run/ra_clip_screen.dart';
import 'package:osratouna_fatha/features/ra_run/ra_html_host.dart';
import 'package:osratouna_fatha/features/ra_run/ra_runner_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('RaClipScreen uses Flame GameWidget, not WebView host', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280 * 2, 720 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: RaClipScreen(reduceMotion: true)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(GameWidget<RaClipGame>), findsOneWidget);
    expect(find.byType(RaHtmlHost), findsNothing);
    // M2-B.1: intro starts immediately — no pre-intro CTA gate.
    expect(find.text('هَيّا نَبْدَأ'), findsNothing);
  });

  testWidgets('RaRunnerScreen uses Flame GameWidget, not WebView host', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280 * 2, 720 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(home: RaRunnerScreen(reduceMotion: true)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(GameWidget<ThaloobRunGame>), findsOneWidget);
    expect(find.byType(RaHtmlHost), findsNothing);
  });
}
