import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:osratouna_fatha/app/app.dart';
import 'package:osratouna_fatha/core/localization/path_strings.dart';
import 'package:osratouna_fatha/features/fatha_path/adventure_path_screen.dart';
import 'package:osratouna_fatha/features/ma_factory/ma_factory_screen.dart';
import 'package:osratouna_fatha/features/ma_intro/ma_intro_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final (int progress, String title, Type screen) in <(int, String, Type)>[
    (4, PathStrings.titleListenMa, MaIntroScreen),
    (5, PathStrings.titlePlayMa, MaFactoryScreen),
  ]) {
    testWidgets('Path step ${progress + 1} opens $screen', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280 * 2, 720 * 2);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(OsratounaApp(home: AdventurePathScreen(initialProgress: progress, forceReduceMotion: true)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      final Finder card = find.text(title);
      expect(card, findsOneWidget);
      await tester.ensureVisible(card);
      await tester.tap(card);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 1200));
      expect(find.byType(screen), findsOneWidget);
      // Leave, and let the first (silent) voice slot's wait run out.
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 6));
    });
  }
}
