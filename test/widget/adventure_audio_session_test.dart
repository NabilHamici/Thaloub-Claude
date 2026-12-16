import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:osratouna_fatha/app/app.dart';
import 'package:osratouna_fatha/core/audio/audio_manager.dart';
import 'package:osratouna_fatha/features/fatha_path/adventure_path_screen.dart';
import 'package:osratouna_fatha/features/fatha_path/widgets/path_node.dart';
import 'package:osratouna_fatha/features/fatha_path/widgets/path_step_card.dart';
import 'package:osratouna_fatha/features/ra_run/ra_clip_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AudioManager audio;
  late List<String> plays;

  setUp(() {
    audio = AudioManager.instance;
    audio.resetSessionForTest();
    plays = <String>[];
    audio.debugAdventurePlayHook = (String path) async {
      plays.add(path);
    };
  });

  tearDown(() async {
    audio.resetSessionForTest();
    await Future<void>.delayed(Duration.zero);
  });

  Future<void> pumpPath(WidgetTester tester, {int progress = 0}) async {
    tester.view.physicalSize = const Size(1280 * 2, 720 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      OsratounaApp(
        home: AdventurePathScreen(
          key: UniqueKey(),
          initialProgress: progress,
          forceReduceMotion: true,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('first Adventure Path entry plays opening audio once', (
    WidgetTester tester,
  ) async {
    await pumpPath(tester);
    expect(plays, <String>[PackAudio.adventureOpen]);
    expect(audio.adventureOpenPlayCount, 1);
  });

  testWidgets('rebuilding Adventure Path does not replay', (
    WidgetTester tester,
  ) async {
    await pumpPath(tester);
    expect(audio.adventureOpenPlayCount, 1);

    await pumpPath(tester);
    expect(plays, <String>[PackAudio.adventureOpen]);
    expect(audio.adventureOpenPlayCount, 1);
  });

  testWidgets('leave and return to Adventure Path does not replay', (
    WidgetTester tester,
  ) async {
    await pumpPath(tester);
    expect(audio.adventureOpenPlayCount, 1);

    await tester.pumpWidget(
      const OsratounaApp(
        home: Scaffold(body: Center(child: Text('elsewhere'))),
      ),
    );
    await tester.pump();

    await pumpPath(tester);
    expect(plays, <String>[PackAudio.adventureOpen]);
    expect(audio.adventureOpenPlayCount, 1);
  });

  testWidgets('navigating into Step 1 does not replay adventure audio', (
    WidgetTester tester,
  ) async {
    await pumpPath(tester, progress: 0);
    expect(audio.adventureOpenPlayCount, 1);

    final Finder current = find.byWidgetPredicate(
      (Widget w) =>
          w is PathStepCard && w.state == PathNodeVisualState.current,
    );
    expect(current, findsOneWidget);
    await tester.tap(current);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    // Drain iris busy-lock timer.
    await tester.pump(const Duration(seconds: 2));

    expect(find.byType(RaClipScreen), findsOneWidget);
    expect(plays, <String>[PackAudio.adventureOpen]);
    expect(audio.adventureOpenPlayCount, 1);
  });

  testWidgets('fresh session after reset can play again', (
    WidgetTester tester,
  ) async {
    await pumpPath(tester);
    expect(audio.adventureOpenPlayCount, 1);

    audio.resetSessionForTest();
    plays = <String>[];
    audio.debugAdventurePlayHook = (String path) async {
      plays.add(path);
    };

    await pumpPath(tester);
    expect(plays, <String>[PackAudio.adventureOpen]);
    expect(audio.adventureOpenPlayCount, 1);
  });
}
