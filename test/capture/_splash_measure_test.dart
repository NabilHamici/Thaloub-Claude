import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

Future<ByteData> _raster(String s, TextStyle st, int w, int h) async {
  final TextPainter tp = TextPainter(text: TextSpan(text: s, style: st), textDirection: TextDirection.rtl)..layout();
  final ui.PictureRecorder r = ui.PictureRecorder();
  tp.paint(ui.Canvas(r), const Offset(20, 0));
  return (await (await r.endRecording().toImage(w, h)).toByteData())!;
}

void main() {
  test('measure fatha', () async {
    await (FontLoader('Cairo')..addFont(Future<ByteData>.value(ByteData.sublistView(File('assets/fonts/Cairo.ttf').readAsBytesSync())))).load();
    const TextStyle st = TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w900, fontSize: 200, height: 1.45);
    final TextPainter tp = TextPainter(text: const TextSpan(text: 'الفتْحَة', style: st), textDirection: TextDirection.rtl)..layout();
    final int w = tp.width.ceil() + 40, h = tp.height.ceil();
    final ByteData a = await _raster('الفَتْحَة', st, w, h);
    final ByteData b = await _raster('الفتْحَة', st, w, h);
    int minX = 1 << 30, minY = 1 << 30, maxX = -1, maxY = -1; double sx = 0, sy = 0, sxx = 0, sxy = 0; int n = 0;
    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        final int i = (y * w + x) * 4 + 3;
        if (a.getUint8(i) > 128 && b.getUint8(i) < 40) {
          n++; sx += x; sy += y; sxx += x * x; sxy += x * y;
          if (x < minX) minX = x; if (x > maxX) maxX = x; if (y < minY) minY = y; if (y > maxY) maxY = y;
        }
      }
    }
    final ui.PictureRecorder rr = ui.PictureRecorder();
    final ui.Canvas cc = ui.Canvas(rr);
    cc.drawRect(Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), Paint()..color = const Color(0xFF150C33));
    final TextPainter tw = TextPainter(text: const TextSpan(text: 'الفَتْحَة', style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w900, fontSize: 200, height: 1.45, color: Colors.white)), textDirection: TextDirection.rtl)..layout();
    tw.paint(cc, const Offset(20, 0));
    final ui.Image im = await rr.endRecording().toImage(w, h);
    File('/private/tmp/claude-501/s/406171575386/scratchpad/word.png').writeAsBytesSync((await im.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
    final List<TextBox> fa = tp.getBoxesForSelection(const TextSelection(baseOffset: 2, extentOffset: 3));
    // ink bounds of whole word
    int wy0 = 1 << 30, wy1 = -1, wx0 = 1 << 30, wx1 = -1;
    for (int y = 0; y < h; y++) { for (int x = 0; x < w; x++) { if (b.getUint8((y * w + x) * 4 + 3) > 128) { if (y < wy0) wy0 = y; if (y > wy1) wy1 = y; if (x < wx0) wx0 = x; if (x > wx1) wx1 = x; } } }
    final double mx = sx / n, my = sy / n; final double slope = (sxy / n - mx * my) / (sxx / n - mx * mx);
    // ignore: avoid_print
    print('slope $slope');
    // ignore: avoid_print
    print('FATHA px=$n bbox x $minX..$maxX y $minY..$maxY centroid ${(sx / n).toStringAsFixed(1)},${(sy / n).toStringAsFixed(1)} | fa box ${fa.map((TextBox t) => '${t.left + 20}..${t.right + 20} ${t.top}..${t.bottom}')} | tp ${tp.width}x${tp.height} ink x $wx0..$wx1 y $wy0..$wy1 baseline ${tp.computeDistanceToActualBaseline(TextBaseline.alphabetic)}');
  });
}
