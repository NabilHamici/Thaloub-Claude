import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:osratouna_fatha/app/app.dart';
import 'package:osratouna_fatha/core/localization/path_strings.dart';
import 'package:osratouna_fatha/features/fatha_path/adventure_path_screen.dart';
import 'package:osratouna_fatha/features/sa_balloons/sa_balloon_screen.dart';
import 'package:osratouna_fatha/features/sa_clip/sa_clip_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Path 4 card opens SaBalloonScreen', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280 * 2, 720 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const OsratounaApp(home: AdventurePathScreen(initialProgress: 3, forceReduceMotion: true)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final Finder card = find.text(PathStrings.titlePlaySa);
    expect(card, findsOneWidget);
    await tester.ensureVisible(card);
    await tester.tap(card);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 1200));

    expect(find.byType(SaBalloonScreen), findsOneWidget);
    expect(find.byType(SaClipScreen), findsNothing);

    // Leave, then let the first voice line's safety timer run out.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
  });
}
