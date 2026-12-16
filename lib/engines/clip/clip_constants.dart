import 'dart:ui';

/// HTML clip timeline constants.
abstract final class ClipConst {
  static const double end = 15.9;
  static const List<double> cuts = <double>[5.0, 8.2, 11.6];
  static const List<double> pulses = <double>[1.3, 5.4, 6.2, 7.0, 14.4];
  static const List<double> ringT = pulses;

  /// Letter path in letter-local space (HTML `LP`).
  static const String letterPathD =
      'M124 -176C148 -56 128 46 62 106C2 160 -92 164 -146 122';

  /// Fallback path length when metrics unavailable (HTML uses ~700).
  static const double letterLenFallback = 700;

  static const List<Color> bands = <Color>[
    Color(0xFF7B3FE4),
    Color(0xFFFFB52E),
    Color(0xFF13A777),
  ];

  /// Floating studio shapes: kind, x, y, size, color, parallax, spin.
  static const List<(String, double, double, double, Color, double, double)>
      shapes = <(String, double, double, double, Color, double, double)>[
    ('c', 70, 90, 120, Color(0xFFFFD966), 0.2, 0.6),
    ('r', 210, 520, 90, Color(0xFFC9B2FF), 0.35, 1),
    ('t', 120, 330, 70, Color(0xFF9FE3C4), 0.5, 2),
    ('p', 330, 110, 60, Color(0xFFFFB5CF), 0.65, 1.2),
    ('s', 1180, 110, 80, Color(0xFF9BD7FF), 0.3, 3),
    ('c', 1200, 520, 150, Color(0xFFFFC08A), 0.8, 0.4),
    ('r', 1020, 70, 70, Color(0xFF9FE3C4), 0.4, 1),
    ('t', 1090, 360, 60, Color(0xFFFFB5CF), 0.7, 2.5),
    ('s', 60, 640, 70, Color(0xFFC9B2FF), 0.9, 2),
    ('p', 760, 660, 60, Color(0xFFFFD966), 1.0, 1.4),
    ('d', 420, 650, 80, Color(0xFF9BD7FF), 0.55, 0.5),
    ('c', 900, 80, 50, Color(0xFFC9B2FF), 0.45, 0.8),
    ('w', 640, 60, 120, Color(0xFFFFC08A), 0.6, 1.2),
    ('s', 1240, 300, 50, Color(0xFFFFD966), 1.1, 0.9),
  ];
}

class ClipCam {
  double cx = 640;
  double cy = 360;
  double z = 1;
}

enum ClipEvKind {
  whoosh,
  letter,
  letterBurst,
  boing,
  chimeHigh,
  letterOnly,
  pop,
  chimeWord,
  word,
  wordBurst,
  chimeChord,
  micTones,
  cheer,
  finalSting,
}

class ClipEv {
  const ClipEv(this.t, this.kind);
  final double t;
  final ClipEvKind kind;
}

/// HTML `EV` visual/audio timeline (pack-mapped at fire time).
const List<ClipEv> kClipEvents = <ClipEv>[
  ClipEv(0.15, ClipEvKind.whoosh),
  ClipEv(1.3, ClipEvKind.letterBurst),
  ClipEv(3.3, ClipEvKind.boing),
  ClipEv(3.7, ClipEvKind.chimeHigh),
  ClipEv(5.4, ClipEvKind.letterOnly),
  ClipEv(6.2, ClipEvKind.letterOnly),
  ClipEv(7.0, ClipEvKind.letterOnly),
  ClipEv(8.55, ClipEvKind.pop),
  ClipEv(9.1, ClipEvKind.chimeWord),
  ClipEv(9.5, ClipEvKind.wordBurst),
  ClipEv(10.5, ClipEvKind.chimeChord),
  ClipEv(12.0, ClipEvKind.micTones),
  ClipEv(14.4, ClipEvKind.cheer),
  ClipEv(15.6, ClipEvKind.finalSting),
];
