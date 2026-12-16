import 'dart:math' as math;
import 'dart:ui';

import '../../features/ra_run/ra_run_config.dart';

/// Ambient particle used by fireflies / falling leaves (HTML `G.ff` / `G.lv`).
class RunAmbientP {
  RunAmbientP({
    required this.x,
    required this.y,
    required this.p,
    this.s = 1,
    this.c = const Color(0xFF9BD84E),
  });

  double x, y, p, s;
  Color c;
}

/// Canvas helpers ported from HTML jungle/paper/obstacle draw functions.
class RunWorldPaint {
  RunWorldPaint(
    this.cx, {
    this.stageW = 1280,
    this.stageTop = 0,
    this.stageBottom = stageH,
  });

  final Canvas cx;

  /// Visible design-space width (1280 at 16:9; wider on expand-width hosts).
  final double stageW;

  /// Top of the paintable band (≤ 0 when the camera shows above the design).
  final double stageTop;

  /// Bottom of the paintable band (≥ 720 when the camera shows below design).
  final double stageBottom;

  static const double gy = RaRunConfig.groundY;
  static const double stageH = 720;

  /// Horizontal overdraw so tiling never ends at the screen edge.
  static const double bleedX = 80;

  double get _cxMid => stageW * 0.5;
  double get _left => -bleedX;
  double get _right => stageW + bleedX;
  double get _width => stageW + bleedX * 2;

  static const List<Color> palFar = <Color>[
    Color(0xFF8ED9A0),
    Color(0xFFBDF0C0),
    Color(0xFF6CC68A),
    Color(0xFF7FB98F),
  ];
  static const List<Color> palMid = <Color>[
    Color(0xFF1F9A4D),
    Color(0xFF5FD67F),
    Color(0xFF0E6B33),
    Color(0xFF6B3E24),
  ];

  static double rnd(num i, num k) {
    final double x = math.sin(i * 127.1 + k * 311.7) * 43758.5453;
    return x - x.floorToDouble();
  }

  void fillRr(
    double x,
    double y,
    double w,
    double h,
    double r,
    Color color,
  ) {
    cx.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, w, h),
        Radius.circular(r),
      ),
      Paint()..color = color,
    );
  }

  // ─── Sky / lighting ───────────────────────────────────────────────────

  void sky() {
    // Extend past the design box so notch/tall-aspect bands never show scaffold.
    cx.drawRect(
      Rect.fromLTRB(_left, stageTop - 40, _right, stageBottom + 40),
      Paint()
        ..shader = Gradient.linear(
          Offset(0, stageTop),
          Offset(0, stageBottom),
          const <Color>[
            Color(0xFFE4FAD2),
            Color(0xFFB7F0A8),
            Color(0xFF86E08E),
            Color(0xFF4FCB74),
          ],
          const <double>[0, 0.38, 0.66, 1],
        ),
    );
  }

  void sunAndRays(double tt, double sunset, {bool reduceMotion = false}) {
    // CSS `#rays` origin is fixed at 82% / -8%; sun disc descends with sunset.
    // On wider stages keep the sun near the right edge of the visible frame.
    final double rayOx = stageW * 0.82;
    const double rayOy = stageH * -0.08;
    final double sunY = 40 + 260 * sunset;
    final double sunX = stageW - (1280 - 1050);
    // `rayp` 6s ease-in-out alternate: opacity .55 ↔ 1
    final double rayOp = reduceMotion
        ? 0.75
        : 0.55 +
            0.45 *
                (0.5 +
                    0.5 *
                        math.sin(tt * (math.pi / 6)));
    final List<(double, double, double)> wedges = <(double, double, double)>[
      (0.04, 0.065, 0.38),
      (0.13, 0.15, 0.28),
      (0.235, 0.26, 0.32),
    ];
    for (final (double aStart, double aEnd, double aBase) in wedges) {
      final double a0 = (168 + aStart * 360) * math.pi / 180;
      final double a1 = (168 + aEnd * 360) * math.pi / 180;
      final Path wedge = Path()
        ..moveTo(rayOx, rayOy)
        ..arcTo(
          Rect.fromCircle(center: Offset(rayOx, rayOy), radius: 1100),
          a0,
          a1 - a0,
          false,
        )
        ..close();
      cx.drawPath(
        wedge,
        Paint()..color = Color.fromRGBO(255, 255, 220, aBase * rayOp),
      );
    }
    // Sun disc (CSS 520×520 → radius 260)
    cx.drawCircle(
      Offset(sunX, sunY),
      260,
      Paint()
        ..shader = Gradient.radial(
          Offset(sunX, sunY),
          260,
          const <Color>[
            Color(0xFFFFFFF0),
            Color(0x99FFFAC8),
            Color(0x00FFFAC8),
          ],
          const <double>[0, 0.3, 0.68],
        ),
    );
  }

  /// DOM `#gsky2` — drawn over sky, under forest (opacity = tn).
  void sunsetSky(double tn) {
    if (tn <= 0) {
      return;
    }
    final Rect band = Rect.fromLTRB(_left, stageTop, _right, stageBottom);
    cx.saveLayer(
      band,
      Paint()..color = Color.fromRGBO(255, 255, 255, tn),
    );
    cx.drawRect(
      band,
      Paint()
        ..shader = Gradient.linear(
          Offset(0, stageTop),
          Offset(0, stageBottom),
          const <Color>[
            Color(0xFFFFEBCB),
            Color(0xFFFFCFA0),
            Color(0xFFFFA985),
            Color(0xFFF58470),
          ],
          const <double>[0, 0.4, 0.74, 1],
        ),
    );
    cx.restore();
  }

  /// Canvas orange wash after fireflies (`rgba(255,140,60,.2*tn)`).
  void sunsetOrange(double tn) {
    if (tn <= 0) {
      return;
    }
    cx.drawRect(
      Rect.fromLTRB(_left, stageTop, _right, stageBottom),
      Paint()..color = Color.fromRGBO(255, 140, 60, 0.2 * tn),
    );
  }

  // ─── Forest ───────────────────────────────────────────────────────────

  void canopyTree(double x, double base, double h, List<Color> pal) {
    cx.drawRect(
      Rect.fromLTWH(x - h * 0.05, base - h * 0.42, h * 0.1, h * 0.44),
      Paint()..color = pal[3],
    );
    cx.drawCircle(Offset(x, base - h * 0.6), h * 0.37, Paint()..color = pal[2]);
    final Paint p0 = Paint()..color = pal[0];
    for (final List<double> c in <List<double>>[
      <double>[-0.24, -0.5, 0.27],
      <double>[0.24, -0.5, 0.27],
      <double>[0, -0.72, 0.3],
      <double>[-0.3, -0.36, 0.22],
      <double>[0.3, -0.36, 0.22],
      <double>[0, -0.4, 0.28],
    ]) {
      cx.drawCircle(Offset(x + c[0] * h, base + c[1] * h), c[2] * h, p0);
    }
    // Highlight blobs (HTML pal[1] @ 0.75 alpha)
    final Paint hi = Paint()..color = pal[1].withValues(alpha: 0.75);
    cx.drawCircle(Offset(x - 0.12 * h, base - 0.8 * h), 0.11 * h, hi);
    cx.drawCircle(Offset(x + 0.17 * h, base - 0.62 * h), 0.07 * h, hi);
  }

  void treeLayer(
    double u,
    double dir,
    double k,
    double spacing,
    double base,
    double hMin,
    double hMax,
    int seed,
    List<Color> pal,
  ) {
    final double sx0 = -dir * u * k;
    final int i0 = ((-300 - sx0) / spacing).floor();
    final int i1 = ((_right + 300 - sx0) / spacing).ceil();
    for (int i = i0; i <= i1; i++) {
      final double x =
          i * spacing + sx0 + (rnd(i, seed) - 0.5) * spacing * 0.4;
      final double h = hMin + (hMax - hMin) * rnd(i, seed + 1);
      canopyTree(x, base, h, pal);
    }
  }

  void canopy() {
    // Fill any band above y=0 (tall aspects) with the same canopy colour.
    cx.drawRect(
      Rect.fromLTRB(_left, stageTop - 40, _right, 70),
      Paint()..color = const Color(0xFF03441C),
    );
    final Paint scallop = Paint()..color = const Color(0xFF03441C);
    for (double x = _left - 20; x < _right + 20; x += 72) {
      cx.drawCircle(Offset(x, 70 + rnd(x.floor(), 3) * 26), 46, scallop);
    }
    // Sparkle dots — density scales with width so wide phones stay filled.
    final Paint spark = Paint()..color = const Color(0xFF0B5E2A);
    final int sparkN = math.max(40, (40 * stageW / 1280).round());
    for (int q = 0; q < sparkN; q++) {
      cx.drawCircle(
        Offset(rnd(q, 8) * stageW, stageTop + rnd(q, 9) * (90 - stageTop)),
        2 + rnd(q, 10) * 3,
        spark,
      );
    }
    // Vines + leaf clusters — spread across the full worldWidth.
    final int vineN = math.max(9, (9 * stageW / 1280).round());
    for (int v = 0; v < vineN; v++) {
      final double vx = rnd(v, 20) * stageW;
      final double len = 110 + rnd(v, 21) * 150;
      final Path vine = Path()
        ..moveTo(vx, 80)
        ..quadraticBezierTo(
          vx + (rnd(v, 22) - 0.5) * 120,
          80 + len * 0.5,
          vx + (rnd(v, 23) - 0.5) * 60,
          80 + len,
        );
      cx.drawPath(
        vine,
        Paint()
          ..color = const Color(0xFF1C9A48)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round,
      );
      final Paint leaf = Paint()..color = const Color(0xFF2FBF5E);
      for (int l = 0; l < 3; l++) {
        cx.save();
        cx.translate(
          vx + (rnd(v, 24 + l) - 0.5) * 30,
          80 + len * (0.3 + l * 0.25),
        );
        cx.rotate(0.6);
        cx.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 20, height: 10),
          leaf,
        );
        cx.restore();
      }
    }
  }

  void forest(double u, double dir) {
    // Light shafts — tile one extra period past each edge.
    final double shaftOff = -((u * 0.05 * dir) % 260);
    final Paint shaft = Paint()..color = const Color(0x38FFFFFF);
    for (double x = shaftOff - 260; x < _right + 20; x += 260) {
      cx.drawRect(Rect.fromLTWH(x, 70, 22, gy - 80), shaft);
    }
    treeLayer(u, dir, 0.1, 240, gy - 30, 190, 250, 1, palFar);
    treeLayer(u, dir, 0.24, 330, gy - 6, 260, 340, 11, palMid);
    canopy();
  }

  // ─── Ground / path ────────────────────────────────────────────────────

  void lily(double x, double y) {
    cx.drawOval(
      Rect.fromCenter(center: Offset(x, y + 3), width: 68, height: 24),
      Paint()..color = const Color(0xFF1E8F55),
    );
    cx.drawOval(
      Rect.fromCenter(center: Offset(x, y), width: 64, height: 22),
      Paint()..color = const Color(0xFF43C97C),
    );
    final Paint petal = Paint()..color = const Color(0xFFFF8FC0);
    for (int p = 0; p < 5; p++) {
      final double a = p * 1.26;
      cx.drawCircle(
        Offset(x + math.cos(a) * 6, y - 6 + math.sin(a) * 3),
        5,
        petal,
      );
    }
    cx.drawCircle(
      Offset(x, y - 6),
      3,
      Paint()..color = const Color(0xFFFFD36B),
    );
  }

  void lane(double u, double dir) {
    final double groundBottom = math.max(stageH, stageBottom);
    final Paint ground = Paint()
      ..shader = Gradient.linear(
        Offset(0, gy - 12),
        Offset(0, groundBottom),
        const <Color>[
          Color(0xFF3FD873),
          Color(0xFF25BD5C),
          Color(0xFF0E8A45),
        ],
        const <double>[0, 0.35, 1],
      );
    cx.drawRect(
      Rect.fromLTRB(_left, gy - 12, _right, groundBottom + 40),
      ground,
    );
    final Paint grass = Paint()..color = const Color(0xFF6FE58A);
    final double so = (-dir * u) % 34;
    for (double x = so - 34; x < _right + 20; x += 34) {
      final double hh = 9 + ((x * 7) % 9 + 9) % 9;
      final Path p = Path()
        ..moveTo(x - 7, gy - 10)
        ..lineTo(x, gy - 10 - hh)
        ..lineTo(x + 7, gy - 10)
        ..close();
      cx.drawPath(p, grass);
    }
    fillRr(_left, gy + 26, _width, 84, 42, const Color(0xFF0FAE8C));
    fillRr(_left, gy + 26, _width, 76, 38, const Color(0xFF2DE3C2));
    // Path dashes / stitch marks
    final double off = ((-dir * u) % 140 + 140) % 140;
    final Paint dash = Paint()..color = const Color(0x8CFFFFFF);
    for (double s2 = off * 1.2; s2 < _right + 40; s2 += 150) {
      fillRr(s2 - 80, gy + 48, 46, 5, 2.5, dash.color);
      fillRr(s2 - 20, gy + 74, 34, 5, 2.5, dash.color);
    }
    // Lily pads along path
    final double lilyOff = ((-dir * u * 0.6) % 260 + 260) % 260;
    for (double lx = lilyOff - 260; lx < _right + 20; lx += 260) {
      lily(lx + 120, gy + 68);
    }
    // Dark under-ground strip — reaches the bottom of the visible world.
    cx.drawRect(
      Rect.fromLTRB(_left, gy + 110, _right, groundBottom + 40),
      Paint()..color = const Color(0xFF0B6E3A),
    );
  }

  // ─── Scenery (floating logs + frog) ───────────────────────────────────

  void logProp(double x, double y) {
    fillRr(x - 80, y - 18, 160, 36, 18, const Color(0xFF7E2F2B));
    fillRr(x - 72, y - 14, 144, 10, 5, const Color(0x59FFB496));
    cx.drawOval(
      Rect.fromCenter(center: Offset(x - 80, y), width: 16, height: 36),
      Paint()..color = const Color(0xFFA34A3F),
    );
    cx.drawOval(
      Rect.fromCenter(center: Offset(x + 80, y), width: 16, height: 36),
      Paint()..color = const Color(0xFFA34A3F),
    );
    final Paint moss = Paint()..color = const Color(0xFF2FB56E);
    cx.save();
    cx.translate(x - 20, y - 22);
    cx.rotate(-0.4);
    cx.drawOval(Rect.fromCenter(center: Offset.zero, width: 28, height: 14), moss);
    cx.restore();
    cx.save();
    cx.translate(x + 14, y - 24);
    cx.rotate(0.5);
    cx.drawOval(Rect.fromCenter(center: Offset.zero, width: 24, height: 12), moss);
    cx.restore();
  }

  void frog(double x, double y, double t) {
    final Paint body = Paint()..color = const Color(0xFF2F8FF5);
    cx.drawOval(
      Rect.fromCenter(center: Offset(x, y - 40), width: 76, height: 68),
      body,
    );
    cx.save();
    cx.translate(x - 40, y - 12);
    cx.rotate(-0.3);
    cx.drawOval(Rect.fromCenter(center: Offset.zero, width: 30, height: 16), body);
    cx.restore();
    cx.save();
    cx.translate(x + 40, y - 12);
    cx.rotate(0.3);
    cx.drawOval(Rect.fromCenter(center: Offset.zero, width: 30, height: 16), body);
    cx.restore();
    cx.drawCircle(Offset(x - 15, y - 70), 14, Paint()..color = const Color(0xFFFFFFFF));
    cx.drawCircle(Offset(x + 15, y - 70), 14, Paint()..color = const Color(0xFFFFFFFF));
    final double bl = (t % 4) < 0.12 ? 0.15 : 1.0;
    final Paint pupil = Paint()..color = const Color(0xFF1A1A2E);
    cx.drawOval(
      Rect.fromCenter(center: Offset(x - 14, y - 70), width: 10, height: 10 * bl),
      pupil,
    );
    cx.drawOval(
      Rect.fromCenter(center: Offset(x + 16, y - 70), width: 10, height: 10 * bl),
      pupil,
    );
    cx.drawArc(
      Rect.fromCenter(center: Offset(x, y - 50), width: 16, height: 16),
      0.2,
      2.7,
      false,
      Paint()
        ..color = const Color(0xFF1A1A2E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  void scenery(double u, double dir, double tt) {
    // Tile logs across the full width with one extra period each side.
    final double wrap = stageW + 420;
    final int n = math.max(4, (wrap / 420).ceil() + 2);
    for (int i = 0; i < n; i++) {
      final double lx =
          ((i * 420 - dir * u * 0.25) % wrap + wrap) % wrap - 200;
      logProp(lx, gy - 250);
    }
    frog(_cxMid, gy - 250 + 2, tt);
  }

  // ─── Ambient particles ────────────────────────────────────────────────

  static void ensureFireflies(
    List<RunAmbientP> ff,
    math.Random rng, {
    double stageW = 1280,
  }) {
    if (ff.isNotEmpty) {
      return;
    }
    final int n = math.max(18, (18 * stageW / 1280).round());
    for (int q = 0; q < n; q++) {
      ff.add(
        RunAmbientP(
          x: rng.nextDouble() * stageW,
          y: 150 + rng.nextDouble() * 380,
          p: rng.nextDouble() * 6,
          s: 0.4 + rng.nextDouble(),
        ),
      );
    }
  }

  static void ensureLeaves(
    List<RunAmbientP> lv,
    math.Random rng, {
    double stageW = 1280,
  }) {
    if (lv.isNotEmpty) {
      return;
    }
    const List<Color> cols = <Color>[
      Color(0xFF9BD84E),
      Color(0xFFF2C94C),
      Color(0xFFE2873D),
    ];
    final int n = math.max(12, (12 * stageW / 1280).round());
    for (int q = 0; q < n; q++) {
      lv.add(
        RunAmbientP(
          x: rng.nextDouble() * stageW,
          y: rng.nextDouble() * 600,
          p: rng.nextDouble() * 6,
          c: cols[q % 3],
        ),
      );
    }
  }

  void fireflies(List<RunAmbientP> ff, double tt, double u, double dir) {
    final double wrap = stageW + 20;
    for (final RunAmbientP f in ff) {
      final double x = ((f.x +
                      math.sin(tt * 0.6 * f.s + f.p) * 40 -
                      dir * u * 0.15) %
                  wrap +
              wrap) %
          wrap -
          10;
      final double y = f.y + math.sin(tt * 0.8 * f.s + f.p * 2) * 24;
      final double a = 0.45 + 0.5 * math.sin(tt * 2.4 * f.s + f.p);
      cx.drawCircle(
        Offset(x, y),
        14,
        Paint()
          ..shader = Gradient.radial(
            Offset(x, y),
            14,
            <Color>[
              Color.fromRGBO(240, 255, 150, a),
              const Color(0x00F0FF96),
            ],
          ),
      );
    }
  }

  void leaves(List<RunAmbientP> lv, double tt, double u, double dir) {
    final double wrap = stageW + 40;
    for (final RunAmbientP l in lv) {
      final double t = tt * 0.5 + l.p;
      final double x = ((l.x + math.sin(t * 2) * 30 - dir * u * 0.3 + t * 20) %
                  wrap +
              wrap) %
          wrap -
          20;
      final double y = (l.y + t * 40) % 640;
      cx.save();
      cx.translate(x, y);
      cx.rotate(math.sin(t * 3) * 1.2);
      cx.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 18, height: 9),
        Paint()..color = l.c.withValues(alpha: 0.8),
      );
      cx.restore();
    }
  }

  // ─── Props ────────────────────────────────────────────────────────────

  void drawOb(String kind, double x, double wob) {
    final double w = wob > 0 ? math.sin(wob * 30) * 5 : 0;
    if (kind == 'stump') {
      _stump(x, wob);
      return;
    }
    cx.save();
    cx.translate(x + w, gy);
    final double shadowW = kind == 'mush'
        ? 62
        : (kind == 'bushP' ? 64 : 84);
    cx.drawOval(
      Rect.fromCenter(center: const Offset(0, 4), width: shadowW * 2, height: 18),
      Paint()..color = const Color(0x4D001E0F),
    );
    if (kind == 'mush') {
      _mush(-24, 0.9);
      _mush(26, 0.7);
      _mush(0, 1.15);
    } else if (kind == 'bushP') {
      final Paint bush = Paint()..color = const Color(0xFF17703C);
      for (final List<double> c in <List<double>>[
        <double>[-34, -24, 30],
        <double>[34, -24, 30],
        <double>[0, -38, 38],
      ]) {
        cx.drawCircle(Offset(c[0], c[1]), c[2], bush);
      }
      final Paint hi = Paint()..color = const Color(0xCC2FB36A);
      cx.drawCircle(const Offset(-8, -56), 12, hi);
      cx.drawCircle(const Offset(26, -40), 8, hi);
    } else {
      final Path tent = Path()
        ..moveTo(-76, 0)
        ..lineTo(0, -104)
        ..lineTo(76, 0)
        ..close();
      cx.drawPath(tent, Paint()..color = const Color(0xFFFF6FA8));
      cx.drawPath(
        tent,
        Paint()
          ..color = const Color(0xFFC23A78)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..strokeJoin = StrokeJoin.round,
      );
      final Path flap = Path()
        ..moveTo(-26, 0)
        ..lineTo(0, -56)
        ..lineTo(26, 0)
        ..close();
      cx.drawPath(flap, Paint()..color = const Color(0xFFFFC93C));
      // Seam highlight
      cx.drawLine(
        const Offset(-40, -30),
        const Offset(-10, -84),
        Paint()
          ..color = const Color(0xFFFFE27A)
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
      );
      if (kind == 'tentlog') {
        fillRr(-52, -134, 104, 34, 17, const Color(0xFF7E2F2B));
        fillRr(-44, -130, 88, 9, 4, const Color(0x59FFB496));
        cx.drawOval(
          Rect.fromCenter(center: const Offset(-52, -117), width: 16, height: 34),
          Paint()..color = const Color(0xFFA34A3F),
        );
        cx.drawOval(
          Rect.fromCenter(center: const Offset(52, -117), width: 16, height: 34),
          Paint()..color = const Color(0xFFA34A3F),
        );
      }
    }
    cx.restore();
  }

  void _mush(double x, double s) {
    fillRr(x - 5 * s, -24 * s, 10 * s, 26 * s, 4 * s, const Color(0xFFFFF1D8));
    final Path cap = Path()
      ..moveTo(x - 24 * s, -24 * s)
      ..arcTo(
        Rect.fromCenter(
          center: Offset(x, -24 * s),
          width: 48 * s,
          height: 38 * s,
        ),
        math.pi,
        math.pi,
        false,
      )
      ..close();
    cx.drawPath(cap, Paint()..color = const Color(0xFFE8344E));
    final Paint spot = Paint()..color = const Color(0xFFFFFFFF);
    for (final List<double> d in <List<double>>[
      <double>[-9, -30, 4],
      <double>[6, -36, 5],
      <double>[12, -26, 3.5],
    ]) {
      cx.drawCircle(Offset(x + d[0] * s, d[1] * s), d[2] * s, spot);
    }
  }

  void _stump(double x, double wob) {
    final double w = wob > 0 ? math.sin(wob * 30) * 5 : 0;
    cx.save();
    cx.translate(x + w, gy);
    cx.drawOval(
      Rect.fromCenter(center: const Offset(0, 4), width: 100, height: 18),
      Paint()..color = const Color(0x4D001E0F),
    );
    final RRect body = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-42, -66, 84, 66),
      const Radius.circular(16),
    );
    cx.drawRRect(
      body,
      Paint()
        ..shader = Gradient.linear(
          const Offset(-40, 0),
          const Offset(40, 0),
          const <Color>[
            Color(0xFF6B3A22),
            Color(0xFF9A5A34),
            Color(0xFF5A2E1C),
          ],
          const <double>[0, 0.5, 1],
        ),
    );
    cx.drawRRect(
      body,
      Paint()
        ..color = const Color(0xFF3A1E12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    cx.drawOval(
      Rect.fromCenter(center: const Offset(0, -66), width: 92, height: 28),
      Paint()..color = const Color(0xFF3CC06A),
    );
    cx.drawOval(
      Rect.fromCenter(center: const Offset(0, -66), width: 92, height: 28),
      Paint()
        ..color = const Color(0xFF1E8F45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    // Moss patches
    final Paint moss = Paint()..color = const Color(0xFF55D981);
    cx.save();
    cx.translate(-16, -72);
    cx.rotate(-0.4);
    cx.drawOval(Rect.fromCenter(center: Offset.zero, width: 20, height: 12), moss);
    cx.restore();
    cx.save();
    cx.translate(12, -74);
    cx.rotate(0.5);
    cx.drawOval(Rect.fromCenter(center: Offset.zero, width: 16, height: 10), moss);
    cx.restore();
    // Growth rings
    final Paint ring = Paint()
      ..color = const Color(0x803C1E0F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    cx.drawCircle(const Offset(0, -34), 12, ring);
    cx.drawCircle(const Offset(0, -34), 5, ring);
    cx.restore();
  }

  void drawPlat(double x, double top, double wid) {
    final double y = gy - top;
    cx.drawOval(
      Rect.fromCenter(
        center: Offset(x, gy + 6),
        width: wid * 0.8,
        height: 16,
      ),
      Paint()..color = const Color(0x2E002814),
    );
    fillRr(x - wid / 2, y + 4, wid, 34, 13, const Color(0xFF5A2E3B));
    fillRr(x - wid / 2 - 4, y - 8, wid + 8, 20, 10, const Color(0xFF2FA04A));
    final Paint tuft = Paint()..color = const Color(0xFF55D981);
    for (double t = -wid / 2 + 14; t < wid / 2; t += 26) {
      final Path p = Path()
        ..moveTo(x + t - 6, y - 6)
        ..lineTo(x + t, y - 16)
        ..lineTo(x + t + 6, y - 6)
        ..close();
      cx.drawPath(p, tuft);
    }
  }

  void drawOrb(double x, double y, double tt, {bool hint = false, String? glyph}) {
    final double p = 0.5 + 0.5 * math.sin(tt * 5);
    final double rad = 70 + 14 * p;
    cx.drawCircle(
      Offset(x, y),
      rad,
      Paint()
        ..shader = Gradient.radial(
          Offset(x, y),
          rad,
          const <Color>[
            Color(0xF2FFFCC8),
            Color(0x80FFF096),
            Color(0x00FFF096),
          ],
          const <double>[0, 0.45, 1],
        ),
    );
    if (hint) {
      cx.drawCircle(
        Offset(x, y),
        54 + 8 * p,
        Paint()
          ..color = Color.fromRGBO(255, 226, 122, 0.5 + 0.4 * p)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7,
      );
    }
    cx.drawCircle(Offset(x, y), 31, Paint()..color = const Color(0xFFFFFFFF));
    _drawRaText(x, y - 1, 46, const Color(0xFFF5A800), glyph ?? RaRunConfig.target);
  }

  void drawCoin(double x, double y, double t) {
    cx.save();
    cx.translate(x, y);
    cx.rotate(math.sin(t * 2) * 0.18);
    final Paint gold = Paint()..color = const Color(0xFFFFD83D);
    for (int k = 0; k < 8; k++) {
      final double a = k * math.pi / 4;
      cx.drawCircle(Offset(math.cos(a) * 19, math.sin(a) * 19), 12, gold);
    }
    cx.drawCircle(Offset.zero, 21, gold);
    _drawRaText(0, -1, 32, const Color(0xFFE39A00), RaRunConfig.target);
    cx.restore();
  }

  void drawSign(double x, String text) {
    cx.save();
    cx.translate(x, gy);
    cx.drawOval(
      Rect.fromCenter(center: const Offset(0, 4), width: 80, height: 14),
      Paint()..color = const Color(0x4D001E0F),
    );
    fillRr(-7, -150, 14, 152, 4, const Color(0xFF8A5A2B));
    final Path board = Path()
      ..moveTo(-84, -176)
      ..lineTo(60, -176)
      ..lineTo(92, -146)
      ..lineTo(60, -116)
      ..lineTo(-84, -116)
      ..close();
    cx.drawPath(board, Paint()..color = const Color(0xFFC77B3D));
    cx.drawPath(
      board,
      Paint()
        ..color = const Color(0xFF7A4520)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    final ParagraphBuilder b = ParagraphBuilder(
      ParagraphStyle(
        textAlign: TextAlign.center,
        fontFamily: 'Cairo',
        fontSize: 40,
        fontWeight: FontWeight.w900,
      ),
    )
      ..pushStyle(
        TextStyle(
          color: const Color(0xFFFFFFFF),
          fontWeight: FontWeight.w900,
          fontFamily: 'Cairo',
          fontSize: 40,
        ),
      )
      ..addText(text);
    final Paragraph p = b.build()..layout(const ParagraphConstraints(width: 160));
    cx.drawParagraph(p, const Offset(-84, -164));
    cx.restore();
  }

  void drawGate(double x) {
    for (int i = 0; i < 3; i++) {
      final Color c = const <Color>[
        Color(0xFF7B3FE4),
        Color(0xFF13A777),
        Color(0xFFF5871F),
      ][i];
      cx.drawArc(
        Rect.fromCircle(center: Offset(x, gy), radius: 150.0 - i * 18),
        math.pi,
        math.pi,
        false,
        Paint()
          ..color = c
          ..style = PaintingStyle.stroke
          ..strokeWidth = 16
          ..strokeCap = StrokeCap.round,
      );
    }
    // Finish star
    final Path star = Path();
    for (int i = 0; i < 10; i++) {
      final double a = -math.pi / 2 + i * math.pi / 5;
      final double r = i.isOdd ? 22 * 0.45 : 22;
      final Offset o = Offset(x + math.cos(a) * r, gy - 190 + math.sin(a) * r);
      if (i == 0) {
        star.moveTo(o.dx, o.dy);
      } else {
        star.lineTo(o.dx, o.dy);
      }
    }
    star.close();
    cx.drawPath(star, Paint()..color = const Color(0xFFFFE27A));
  }

  // ─── Paper pass ───────────────────────────────────────────────────────

  void doodle(int k, double x, double y, Color col) {
    cx.save();
    cx.translate(x, y);
    final Paint stroke = Paint()
      ..color = col
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    if (k == 0) {
      final Path star = Path();
      for (int i = 0; i < 10; i++) {
        final double a = -math.pi / 2 + i * math.pi / 5;
        final double r = i.isOdd ? 12.0 : 30.0;
        final Offset o = Offset(math.cos(a) * r, math.sin(a) * r);
        if (i == 0) {
          star.moveTo(o.dx, o.dy);
        } else {
          star.lineTo(o.dx, o.dy);
        }
      }
      star.close();
      cx.drawPath(star, stroke);
    } else if (k == 1) {
      final Path heart = Path()
        ..moveTo(0, 22)
        ..cubicTo(-44, -6, -20, -34, 0, -12)
        ..cubicTo(20, -34, 44, -6, 0, 22);
      cx.drawPath(heart, stroke);
    } else if (k == 2) {
      final Path spiral = Path();
      for (int q = 0; q < 40; q++) {
        final double a2 = q * 0.5;
        final double r2 = 2 + q * 0.9;
        final Offset o = Offset(math.cos(a2) * r2, math.sin(a2) * r2);
        if (q == 0) {
          spiral.moveTo(o.dx, o.dy);
        } else {
          spiral.lineTo(o.dx, o.dy);
        }
      }
      cx.drawPath(spiral, stroke);
    } else {
      cx.drawCircle(Offset.zero, 16, stroke);
      for (int m = 0; m < 8; m++) {
        final double a3 = m * math.pi / 4;
        cx.drawLine(
          Offset(math.cos(a3) * 24, math.sin(a3) * 24),
          Offset(math.cos(a3) * 36, math.sin(a3) * 36),
          stroke,
        );
      }
    }
    cx.restore();
  }

  void bushRow(
    double x0,
    double x1,
    double par,
    double r,
    double y,
    Color col,
    double u,
    double dir,
  ) {
    final double off = -dir * u * par;
    final double sp = r * 1.4;
    final int i0 = ((x0 - off) / sp).floor() - 1;
    final int i1 = ((x1 - off) / sp).ceil() + 1;
    final Paint fill = Paint()..color = col;
    for (int i = i0; i <= i1; i++) {
      final double x = i * sp + off;
      final double rr2 = r * (0.85 + 0.3 * rnd(i, 5));
      cx.drawCircle(Offset(x, y), rr2, fill);
    }
  }

  void paperPass(double u, double dir, double Function(double w) sxFn) {
    final double a = sxFn(RaRunConfig.paperW1);
    final double b = sxFn(RaRunConfig.paperW0);
    final double lo = math.min(a, b);
    final double hi = math.max(a, b);
    if (hi <= _left || lo >= _right) {
      return;
    }
    final double x0 = math.max(_left, lo);
    final double x1 = math.min(_right, hi);
    final double y1 = math.max(stageH, stageBottom);
    cx.save();
    cx.clipRect(Rect.fromLTRB(x0, stageTop, x1, y1));
    cx.drawRect(
      Rect.fromLTRB(x0, stageTop, x1, y1),
      Paint()..color = const Color(0xFFFFFDF4),
    );
    final Paint line = Paint()
      ..color = const Color(0x669EB0D7)
      ..strokeWidth = 2;
    for (double y = 96; y < y1; y += 38) {
      cx.drawLine(Offset(x0, y), Offset(x1, y), line);
    }
    // Pink margin rules
    final Paint margin = Paint()
      ..color = const Color(0x99F07896)
      ..strokeWidth = 3;
    final int m0 = (RaRunConfig.paperW0 / 1100).floor();
    final int m1 = (RaRunConfig.paperW1 / 1100).ceil();
    for (int i = m0; i <= m1; i++) {
      final double mx = sxFn(i * 1100.0);
      cx.drawLine(Offset(mx, stageTop), Offset(mx, y1), margin);
    }
    // Doodles
    const List<Color> cols = <Color>[
      Color(0xFFFFB3C7),
      Color(0xFF9ED8F5),
      Color(0xFFFFD66B),
      Color(0xFFB9E3A5),
    ];
    final int d0 = (RaRunConfig.paperW0 / 430).floor();
    final int d1 = (RaRunConfig.paperW1 / 430).ceil();
    for (int i = d0; i <= d1; i++) {
      final double dx = sxFn(i * 430 + rnd(i, 2) * 220);
      if (dx > x0 - 60 && dx < x1 + 60) {
        doodle(i % 4, dx, 150 + rnd(i, 3) * 250, cols[(i * 3) % 4]);
      }
    }
    bushRow(x0, x1, 0.6, 70, gy + 52, const Color(0xFF2F8A4F), u, dir);
    bushRow(x0, x1, 1.0, 80, gy + 84, const Color(0xFF1B5E34), u, dir);
    cx.drawRect(
      Rect.fromLTRB(x0, gy + 96, x1, y1),
      Paint()..color = const Color(0xFF1B5E34),
    );
    cx.restore();
    // Candy edge beads
    for (final double edge in <double>[lo, hi]) {
      if (edge < _left - 30 || edge > _right + 30) {
        continue;
      }
      for (double y2 = stageTop + 10; y2 < y1 + 10; y2 += 26) {
        final bool alt = ((y2 / 26).floor() % 2) == 1;
        cx.drawCircle(
          Offset(edge, y2),
          9,
          Paint()
            ..color = alt
                ? const Color(0xFF13A777)
                : const Color(0xFF2DE3C2),
        );
      }
    }
  }

  void drawRibbon(
    List<({double w, double y, Color c})> rib,
    double hy,
    double foxX,
    double dir,
    double Function(double w) sxFn,
  ) {
    if (rib.isEmpty) {
      return;
    }
    final List<Offset> pts = <Offset>[Offset(foxX - dir * 14, hy)];
    final List<Color> cols = <Color>[RaRunConfig.ribColors[0]];
    for (int i = rib.length - 1; i >= 0; i--) {
      pts.add(Offset(sxFn(rib[i].w) - dir * 14, rib[i].y));
      cols.add(rib[i].c);
    }
    for (int j = 0; j < pts.length - 1; j++) {
      cx.drawLine(
        pts[j],
        pts[j + 1],
        Paint()
          ..color = cols[math.min(j + 1, cols.length - 1)]
          ..strokeWidth = 22
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
    // White highlight stroke (HTML globalAlpha .4, width 6, y-5)
    final Paint hi = Paint()
      ..color = const Color(0x66FFFFFF)
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    for (int j = 0; j < pts.length - 1; j++) {
      cx.drawLine(
        Offset(pts[j].dx, pts[j].dy - 5),
        Offset(pts[j + 1].dx, pts[j + 1].dy - 5),
        hi,
      );
    }
  }

  void _drawRaText(double x, double y, double size, Color color, String glyph) {
    final ParagraphBuilder b = ParagraphBuilder(
      ParagraphStyle(
        textAlign: TextAlign.center,
        fontFamily: 'Cairo',
        fontSize: size,
        fontWeight: FontWeight.w900,
      ),
    )
      ..pushStyle(
        TextStyle(
          color: color,
          fontFamily: 'Cairo',
          fontSize: size,
          fontWeight: FontWeight.w900,
        ),
      )
      ..addText(glyph);
    final Paragraph p = b.build()
      ..layout(ParagraphConstraints(width: size * 2));
    cx.drawParagraph(p, Offset(x - size, y - size * 0.55));
  }
}
