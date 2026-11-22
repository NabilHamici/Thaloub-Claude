import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:osratouna_fatha/app/theme/app_theme.dart';
import 'package:osratouna_fatha/app/widgets/widgets.dart';

void main() {
  Widget wrap(Widget child) {
    return MaterialApp(
      theme: AppTheme.light(),
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(body: Center(child: child)),
      ),
    );
  }

  group('PrimaryButton', () {
    testWidgets('renders, presses, callback, min height 72', (WidgetTester tester) async {
      var tapped = 0;
      await tester.pumpWidget(
        wrap(
          PrimaryButton(
            label: 'هَيّا نُكْمِل',
            onPressed: () => tapped++,
          ),
        ),
      );
      expect(find.text('هَيّا نُكْمِل'), findsOneWidget);
      final Size size = tester.getSize(find.byType(PrimaryButton));
      expect(size.height, greaterThanOrEqualTo(AppSpacing.touchPrimary));
      await tester.tap(find.byType(PrimaryButton));
      await tester.pumpAndSettle();
      expect(tapped, 1);
    });
  });

  group('GlassIconButton', () {
    testWidgets('renders, callback, min 56', (WidgetTester tester) async {
      var tapped = 0;
      await tester.pumpWidget(
        wrap(
          GlassIconButton(
            icon: Icons.volume_up_rounded,
            onPressed: () => tapped++,
          ),
        ),
      );
      final Size size = tester.getSize(find.byType(GlassIconButton));
      expect(size.width, greaterThanOrEqualTo(AppSpacing.touchSecondary));
      expect(size.height, greaterThanOrEqualTo(AppSpacing.touchSecondary));
      await tester.tap(find.byType(GlassIconButton));
      await tester.pumpAndSettle();
      expect(tapped, 1);
    });
  });

  group('StarChip BadgePill ContentCard PathTrail', () {
    testWidgets('StarChip shows count', (WidgetTester tester) async {
      await tester.pumpWidget(wrap(const StarChip(count: 7)));
      expect(find.text('7'), findsOneWidget);
      expect(find.byIcon(Icons.star_rounded), findsOneWidget);
    });

    testWidgets('BadgePill shows label', (WidgetTester tester) async {
      await tester.pumpWidget(wrap(const BadgePill(label: 'جديد')));
      expect(find.text('جديد'), findsOneWidget);
    });

    testWidgets('ContentCard shows label tab', (WidgetTester tester) async {
      await tester.pumpWidget(wrap(const ContentCard(label: 'رَسَمَ')));
      expect(find.text('رَسَمَ'), findsOneWidget);
    });

    testWidgets('PathTrail has 9 stops', (WidgetTester tester) async {
      final List<PathStopData> stops = PathTrail.rasamaStarter();
      await tester.pumpWidget(
        wrap(PathTrail(stops: stops, reduceMotion: true)),
      );
      final PathTrail trail = tester.widget(find.byType(PathTrail));
      expect(trail.stops.length, 9);
      expect(stops.where((PathStopData s) => s.kind == PathStopKind.clip).length, 3);
      expect(stops.where((PathStopData s) => s.kind == PathStopKind.game).length, 6);
      expect(stops.first.state, PathStopState.current);
    });
  });
}
