import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/engines/clip/clip_constants.dart';
import 'package:osratouna_fatha/engines/clip/clip_easing.dart';
import 'package:osratouna_fatha/engines/clip/ra_clip_game.dart';

void main() {
  test('clip easing matches HTML helper shapes', () {
    expect(seg(0, 0, 1), 0);
    expect(seg(1, 0, 1), 1);
    expect(seg(0.5, 0, 1, ClipE.lin), closeTo(0.5, 1e-9));
    expect(ClipE.easeOut(0), 0);
    expect(ClipE.easeOut(1), 1);
    expect(ClipE.easeIn(0.5), closeTo(0.125, 1e-9));
    expect(ClipE.back(1), closeTo(1, 1e-6));
    expect(spring(0, 1), 0);
    expect(spring(1, 1), 0); // u<=0 → 0 (HTML)
    expect(spring(1.2, 1), greaterThan(0.5));
    expect(bump(1, 1), closeTo(1, 1e-9));
    expect(bump(0.5, 1), 0);
  });

  test('clip constants mirror HTML CUTS / PULSES / SH / EV', () {
    expect(ClipConst.end, 15.9);
    expect(ClipConst.cuts, <double>[5.0, 8.2, 11.6]);
    expect(ClipConst.pulses, <double>[1.3, 5.4, 6.2, 7.0, 14.4]);
    expect(ClipConst.shapes.length, 14);
    expect(kClipEvents.length, 14);
    expect(kClipEvents.first.t, 0.15);
    expect(kClipEvents.last.t, 15.6);
  });

  test('RaClipGame camera and poses follow HTML shot script', () {
    final RaClipGame g = RaClipGame(reduceMotion: true);
    expect(g.shotOf(0.5), 1);
    expect(g.shotOf(5.4), 2);
    expect(g.shotOf(9.1), 3);
    expect(g.shotOf(12.0), 4);

    g.seek(2.0);
    expect(g.cam.z, greaterThan(1.0));
    expect(g.thaloob.performance, anyOf('curious', 'hello'));

    g.seek(6.2);
    expect(g.cam.z, closeTo(1.3, 0.15));
    expect(g.thaloob.performance, 'talking');

    g.seek(9.5);
    expect(g.thaloob.worldX, closeTo(270, 1e-6));
    expect(g.thaloob.performance, 'curious');

    g.seek(14.4);
    expect(g.thaloob.worldX, closeTo(330, 1e-6));
    expect(g.thaloob.performance, 'celebrate');
  });

  test('seek marks prior EV indices fired', () {
    final RaClipGame g = RaClipGame(reduceMotion: true);
    g.seek(9.0);
    expect(g.fired.contains(0), isTrue);
    expect(g.fired.contains(7), isTrue); // 8.55 pop
    expect(g.fired.contains(8), isFalse); // 9.1 chimeWord
  });
}
