import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:osratouna_fatha/app/app.dart';
import 'package:osratouna_fatha/app/widgets/path_trail.dart';
import 'package:osratouna_fatha/features/home/home_screen.dart';

void main() {
  const List<Size> sizes = <Size>[
    Size(667, 375),
    Size(844, 390),
    Size(932, 430),
    Size(1024, 768),
    Size(960, 600),
  ];

  for (final Size size in sizes) {
    testWidgets('Home fits ${size.width}x${size.height} with CTA + 9 stops', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = Size(size.width * 2, size.height * 2);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const OsratounaApp(
          home: HomeScreen(forceReduceMotion: true),
        ),
      );
      await tester.pump(); // entrance may jump to 1
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('هَيّا نُكْمِل'), findsOneWidget);
      expect(find.byType(PathTrail), findsOneWidget);
      final PathTrail trail = tester.widget(find.byType(PathTrail));
      expect(trail.stops.length, 9);

      expect(tester.takeException(), isNull);
    });
  }
}
