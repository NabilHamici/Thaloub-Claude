import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:osratouna_fatha/app/app.dart';
import 'package:osratouna_fatha/core/localization/app_fonts.dart';
import 'package:osratouna_fatha/features/home/font_test_screen.dart';

void main() {
  testWidgets('FontTestScreen shows Arabic QA strings', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const OsratounaApp(
        home: FontTestScreen(focusFamily: 'Cairo'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(FontTestScreen), findsOneWidget);
    expect(find.textContaining('FontTestScreen'), findsOneWidget);
    expect(find.text(FontQaStrings.sentenceHaya), findsWidgets);
    expect(find.text(FontQaStrings.wordRasama), findsWidgets);
    expect(find.text('رَ'), findsWidgets);
    expect(find.text('سَ'), findsWidgets);
    expect(find.text('مَ'), findsWidgets);
    expect(find.text(FontQaStrings.joinedSam), findsWidgets);

    final MaterialApp app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.locale, const Locale('ar'));
  });
}
