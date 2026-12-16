import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// AR-01 (PDF p13, p22 §7.1, p29): the mandatory Arabic golden cases, drawn
/// from logical Unicode with the bundled teaching font (Cairo).
///
/// Joining is checked physically, independent of glyph ids: a run of joined
/// letters is one piece of ink; a non-joining letter (ا أ د ذ ر ز و) leaves a
/// gap after it. Each word is drawn and its large ink pieces are counted
/// (dots, hamza and the fatha are small and ignored). The same letters forced
/// apart with ZERO WIDTH NON-JOINER must give more pieces: the check can fail.
/// The baseline image (goldens/arabic_shaping_cases.png) is for human review
/// and regression; it was generated on macOS and is platform-specific.
///
/// (A presentation-form oracle was tried first and rejected: Cairo draws the
/// U+FExx code points with different metrics, e.g. يَ 46 px vs 30 px, so
/// pixel identity is not a valid criterion for this font.)
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final FontLoader cairo = FontLoader('Cairo')..addFont(rootBundle.load('assets/fonts/Cairo.ttf'));
    await cairo.load();
  });

  // word, expected large ink pieces, PDF note.
  const List<(String, int, String)> cases = <(String, int, String)>[
    ('رَسَمَ', 2, 'ر does not join; س and م join: رَ | سَمَ'),
    ('مَسَكَ', 1, 'contextual shaping in a connected chain: one piece'),
    ('دَفَعَ', 2, 'د does not join the next letter: دَ | فَعَ'),
    ('وَقَفَ', 2, 'و does not join the next letter: وَ | قَفَ'),
    ('أَكَلَ', 2, 'hamza on alef; أ does not join: أَ | كَلَ'),
    ('يَ', 1, 'a letter with fatha on its own'),
  ];
  const List<double> sizes = <double>[24, 48, 96, 160];

  for (final (String, int, String) c in cases) {
    test('${c.$1}: ${c.$3} — at ${sizes.join('/')} px', () async {
      final List<String> letters = <String>[for (int i = 0; i < c.$1.length; i += 2) c.$1.substring(i, i + 2)];
      for (final double size in sizes) {
        final _Ink word = await _render(c.$1, size);
        expect(word.pieces(), c.$2, reason: '${c.$1} @ $size px: joined pieces');
        if (letters.length > 1 && c.$2 < letters.length) {
          final _Ink apart = await _render(letters.join('\u200C'), size);
          // Isolated ك has a separate inner mark in Cairo, so "apart" can count
          // more than one piece per letter; it must never match the joined word.
          expect(apart.pieces(), greaterThanOrEqualTo(letters.length), reason: '${c.$1} @ $size px: forced apart, every letter separates');
          expect(apart.pieces(), greaterThan(c.$2), reason: '${c.$1} @ $size px: the check tells joined from apart');
        }
      }
    });
  }

  test('the fatha is drawn above its letter at every size (PDF p22)', () async {
    for (final String l in <String>['رَ', 'سَ', 'مَ', 'يَ', 'دَ', 'كَ']) {
      for (final double size in sizes) {
        final _Ink bare = await _render(l.substring(0, 1), size, width: size * 3);
        final _Ink full = await _render(l, size, width: size * 3);
        final (double, double)? mark = full.diffCentroid(bare);
        expect(mark, isNotNull, reason: '$l @ $size: the fatha is drawn');
        expect(mark!.$2, lessThan(bare.inkCentroid()!.$2), reason: '$l @ $size: the fatha sits above the letter');
      }
    }
  });

  test('RTL: the first logical letter is drawn on the right, not mirrored (RTL-01)', () {
    for (final String w in <String>['رَسَمَ', 'مَسَكَ', 'دَفَعَ', 'وَقَفَ', 'أَكَلَ']) {
      final TextPainter tp = TextPainter(text: TextSpan(text: w, style: const TextStyle(fontFamily: 'Cairo', fontSize: 64)), textDirection: TextDirection.rtl)..layout();
      final List<TextBox> first = tp.getBoxesForSelection(const TextSelection(baseOffset: 0, extentOffset: 2));
      final List<TextBox> last = tp.getBoxesForSelection(TextSelection(baseOffset: w.length - 2, extentOffset: w.length));
      expect(first.first.left, greaterThan(last.first.left), reason: w);
      tp.dispose();
    }
  });

  testWidgets('golden images of the six cases, as tiles and as the joined word', (WidgetTester tester) async {
    // A reviewable picture (test/golden/goldens/arabic_shaping_cases.png):
    // the logical word, then its letters as separate tiles (PDF p6: isolated
    // tiles, then the final connected form).
    final ui.PictureRecorder rec = ui.PictureRecorder();
    final Canvas canvas = Canvas(rec);
    canvas.drawRect(const Rect.fromLTWH(0, 0, 900, 720), Paint()..color = const Color(0xFFFFFFFF));
    double y = 10;
    for (final (String, int, String) c in cases) {
      final TextPainter word = TextPainter(text: TextSpan(text: c.$1, style: const TextStyle(fontFamily: 'Cairo', fontSize: 64, color: Color(0xFF2B1A5C))), textDirection: TextDirection.rtl)..layout();
      word.paint(canvas, Offset(880 - word.width, y));
      final List<String> letters = <String>[for (int i = 0; i < c.$1.length; i += 2) c.$1.substring(i, i + 2)];
      double x = 520;
      for (final String l in letters) {
        final TextPainter tile = TextPainter(text: TextSpan(text: l, style: const TextStyle(fontFamily: 'Cairo', fontSize: 64, color: Color(0xFF7C5CFF))), textDirection: TextDirection.rtl)..layout();
        x -= tile.width + 24;
        tile.paint(canvas, Offset(x, y));
      }
      y += 118;
    }
    final ui.Picture picture = rec.endRecording();
    late ui.Image image;
    await tester.runAsync(() async => image = await picture.toImage(900, 720));
    await expectLater(image, matchesGoldenFile('goldens/arabic_shaping_cases.png'));
  });
}

class _Ink {
  _Ink(this.width, this.height, this.pixels);
  final int width, height;
  final Uint8List pixels;

  bool _on(int x, int y) => pixels[(y * width + x) * 4 + 3] > 40;

  (double, double)? inkCentroid() => _centroid(_on);

  /// Ink pieces (8-connected) at least 18% the size of the largest: letter
  /// bodies count; dots, hamza and harakat do not.
  int pieces() {
    final List<int> label = List<int>.filled(width * height, 0);
    final List<int> sizes = <int>[];
    for (int i = 0; i < width * height; i++) {
      if (label[i] != 0 || !_on(i % width, i ~/ width)) {
        continue;
      }
      final int id = sizes.length + 1;
      int n = 0;
      final List<int> stack = <int>[i];
      label[i] = id;
      while (stack.isNotEmpty) {
        final int p = stack.removeLast();
        n++;
        final int px = p % width, py = p ~/ width;
        for (int dy = -1; dy <= 1; dy++) {
          for (int dx = -1; dx <= 1; dx++) {
            final int x = px + dx, y = py + dy;
            if (x < 0 || y < 0 || x >= width || y >= height) {
              continue;
            }
            final int q = y * width + x;
            if (label[q] == 0 && _on(x, y)) {
              label[q] = id;
              stack.add(q);
            }
          }
        }
      }
      sizes.add(n);
    }
    if (sizes.isEmpty) {
      return 0;
    }
    final int big = sizes.reduce((int a, int b) => a > b ? a : b);
    return sizes.where((int n) => n >= big * .18).length;
  }

  /// Centre of the ink present here and absent in [other].
  (double, double)? diffCentroid(_Ink other) => _centroid((int x, int y) => _on(x, y) && !other._on(x, y));

  (double, double)? _centroid(bool Function(int x, int y) f) {
    double sx = 0, sy = 0;
    int n = 0;
    for (int y = 0; y < height; y++) {
      for (int x = 0; x < width; x++) {
        if (f(x, y)) {
          sx += x;
          sy += y;
          n++;
        }
      }
    }
    return n == 0 ? null : (sx / n, sy / n);
  }
}

Future<_Ink> _render(String text, double size, {double? width}) async {
  final TextPainter tp = TextPainter(text: TextSpan(text: text, style: TextStyle(fontFamily: 'Cairo', fontSize: size, color: const Color(0xFF000000))), textDirection: TextDirection.rtl)..layout();
  final int w = (width ?? tp.width + size).ceil();
  final int h = (tp.height + size * .5).ceil();
  final ui.PictureRecorder rec = ui.PictureRecorder();
  // Right-aligned, as RTL text sits.
  tp.paint(Canvas(rec), Offset(w - tp.width - size * .25, size * .25));
  final ui.Image img = await rec.endRecording().toImage(w, h);
  final ByteData data = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
  tp.dispose();
  return _Ink(w, h, data.buffer.asUint8List());
}
