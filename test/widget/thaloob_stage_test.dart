import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:osratouna_fatha/app/app.dart';
import 'package:osratouna_fatha/character/thaloob/thaloob.dart';
import 'package:osratouna_fatha/design_system/components/speech_bubble.dart';
import 'package:osratouna_fatha/core/localization/home_strings.dart';
import 'package:osratouna_fatha/design_system/components/adventure_card.dart';
import 'package:osratouna_fatha/features/home/home_screen.dart';
import 'package:osratouna_fatha/features/home/widgets/home_world.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const List<(String, Size, double, double)> devices =
      <(String, Size, double, double)>[
        ('iphone844', Size(844, 390), 59, 0),
        ('iphone932', Size(932, 430), 0, 0),
        ('ipad1024', Size(1024, 768), 0, 0),
        ('android915', Size(915, 412), 0, 0),
        ('tablet1280', Size(1280, 800), 0, 0),
        ('iphone874', Size(874, 402), 62, 62),
      ];

  Future<void> pumpHome(
    WidgetTester tester, {
    required Size logical,
    required double safeLeft,
    double safeRight = 0,
  }) async {
    tester.view.physicalSize = logical;
    tester.view.devicePixelRatio = 1;
    final FakeViewPadding inset = FakeViewPadding(
      left: safeLeft,
      right: safeRight,
    );
    tester.view.padding = inset;
    tester.view.viewPadding = inset;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);

    await tester.pumpWidget(
      const OsratounaApp(home: HomeScreen(forceReduceMotion: true)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
  }

  double feetXFromFox(Rect fox) {
    final Rect b = CodeThaloobController.kVisibleBounds;
    final Offset f = CodeThaloobController.kFeetAnchor;
    return fox.left + (f.dx - b.left) / b.width * fox.width;
  }

  for (final (String name, Size logical, double safeLeft, double safeRight)
      in devices) {
    testWidgets('Thaloob placement on $name', (WidgetTester tester) async {
      await pumpHome(
        tester,
        logical: logical,
        safeLeft: safeLeft,
        safeRight: safeRight,
      );

      final Rect fox = tester.getRect(find.byType(ThaloobView));
      final Rect pad = tester.getRect(find.byType(ThaloubLaunchPad));
      final Rect bubble = tester.getRect(find.byType(SpeechBubble));
      final Rect cta = tester.getRect(find.text(HomeStrings.cta));
      final List<Rect> cards = <Rect>[for (final Element e in find.byType(AdventureCard).evaluate()) tester.getRect(find.byWidget(e.widget))];
      final double feetX = feetXFromFox(fox);

      // (a) Thaloob inside the safe area, left of every card.
      expect(fox.left, greaterThanOrEqualTo(safeLeft - 2));
      expect(cards, hasLength(4));
      final double gridLeft = cards.map((Rect r) => r.left).reduce((double a, double b) => a < b ? a : b);
      expect(fox.right, lessThanOrEqualTo(gridLeft + 2), reason: 'Thaloob ${fox.right} runs into the grid at $gridLeft');

      // (b) Large: the main character. Phone landscapes keep ≥ 55 % of height;
      // taller tablet canvases are width-limited by DesignStage, so ≥ 35 %.
      final double minFoxFrac = logical.width / logical.height >= 1.9 ? 0.55 : 0.35;
      expect(fox.height, greaterThanOrEqualTo(logical.height * minFoxFrac), reason: 'fox ${fox.height} on $name');

      // (c) Standing on the launch pad: pad centred on his feet, feet on it.
      expect(pad.center.dx, closeTo(feetX, 2));
      expect(fox.bottom, greaterThanOrEqualTo(pad.top - 2));
      expect(fox.bottom, lessThanOrEqualTo(pad.bottom + 2));
      // The button sits under him, never on him.
      expect(cta.top, greaterThanOrEqualTo(fox.bottom - 6), reason: 'CTA over Thaloob on $name');

      // (d) Bubble on-screen and above his head (never over his face).
      final Rect b = CodeThaloobController.kVisibleBounds;
      final double headY = fox.top + (CodeThaloobController.kHeadAnchor.dy - b.top) / b.height * fox.height;
      expect(bubble.left, greaterThanOrEqualTo(safeLeft - 2));
      expect(bubble.top, greaterThanOrEqualTo(-1));
      expect(bubble.right, lessThanOrEqualTo(logical.width + 2));
      expect(bubble.bottom, lessThanOrEqualTo(headY + 4), reason: 'bubble over the face on $name');

      // (e) All four cards on screen, inside the safe area, not overlapping.
      for (int i = 0; i < cards.length; i++) {
        final Rect r = cards[i];
        expect(r.left, greaterThanOrEqualTo(safeLeft - 1));
        expect(r.right, lessThanOrEqualTo(logical.width - safeRight + 1));
        expect(r.top, greaterThanOrEqualTo(0));
        expect(r.bottom, lessThanOrEqualTo(logical.height));
        for (int j = i + 1; j < cards.length; j++) {
          expect(r.overlaps(cards[j].deflate(1)), isFalse, reason: 'cards $i and $j overlap on $name');
        }
      }
    });
  }

  test('rig feet screen point == layout feet (3 sizes)', () {
    const List<Size> stages = <Size>[
      Size(1558, 720),
      Size(1280, 960),
      Size(1565, 720),
    ];
    final Rect bounds = CodeThaloobController.kVisibleBounds;
    final Offset feet = CodeThaloobController.kFeetAnchor;
    final Offset head = CodeThaloobController.kHeadAnchor;
    final Rect seat = Rect.fromLTRB(
      bounds.left,
      bounds.top,
      bounds.right,
      feet.dy,
    );

    for (final Size stage in stages) {
      final ThaloobStageLayout layout = ThaloobStageLayout.resolve(
        stageSize: stage,
        safePadding: const EdgeInsets.only(left: 100),
        topBarHeight: 102,
        bounds: bounds,
        feet: feet,
        head: head,
      );

      final ThaloobScene scene = ThaloobScene()
        ..heroFit = true
        ..fitSize = layout.puppetSize
        ..fitBounds = seat
        ..fitFeet = feet;
      final Map<String, Matrix4> parts = renderParts(
        'front',
        ThaloobJoints(),
        scene,
      );
      final Matrix4 vm = parts['__view']!;
      final Offset rigFeet = MatrixUtils.transformPoint(vm, feet);

      expect(
        rigFeet.dx,
        closeTo(layout.feetInPuppet.dx, 0.5),
        reason: 'feetX stage=$stage',
      );
      expect(
        rigFeet.dy,
        closeTo(layout.feetInPuppet.dy, 0.5),
        reason: 'feetY stage=$stage',
      );
    }
  });
}
