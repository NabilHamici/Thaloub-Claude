import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:osratouna_fatha/app/app.dart';
import 'package:osratouna_fatha/core/localization/path_strings.dart';
import 'package:osratouna_fatha/features/fatha_path/adventure_path_screen.dart';
import 'package:osratouna_fatha/features/ra_run/ra_clip_screen.dart';
import 'package:osratouna_fatha/features/sa_clip/sa_clip_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Path 3 current card opens SaClipScreen', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280 * 2, 720 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const OsratounaApp(
        home: AdventurePathScreen(
          initialProgress: 2,
          forceReduceMotion: true,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // unlockAllCards may mark many cards "current" — open Path 3 by title.
    final Finder card = find.text(PathStrings.titleListenSa);
    expect(card, findsOneWidget);
    await tester.ensureVisible(card);
    await tester.tap(card);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 1200));

    expect(find.byType(SaClipScreen), findsOneWidget);
    expect(find.byType(RaClipScreen), findsNothing);
  });
}
