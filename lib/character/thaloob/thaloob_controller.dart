import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// MVP / §7 animation states. Engines talk only to [ThaloobController].
enum ThaloobState {
  idle,
  enter,
  wave,
  talk,
  run,
  jump,
  stumble,
  cheer,
  hmm,
  point,
  paint,
  giggle,
}

enum ThaloobProp { none, brush, basket }

enum ThaloobEventKind { contact, landed, finished }

class ThaloobEvent {
  const ThaloobEvent(this.kind, {this.state});

  final ThaloobEventKind kind;
  final ThaloobState? state;
}

/// Renderer-agnostic contract (context §7). Home + engines use this only.
abstract class ThaloobController {
  ThaloobState get state;
  ThaloobProp get prop;
  Offset? get lookPoint;
  Stream<ThaloobEvent> get events;

  /// Full art bounds in art units (includes tail + raised-arm overhang).
  Rect get visibleBounds;

  /// Ground contact in art units (foot pivot).
  Offset get feetAnchor;

  /// Head / speech target in art units.
  Offset get headAnchor;

  /// Plays [s]. When [loop] is true, holds the pose until another play/clear.
  void play(ThaloobState s, {double? lookAngle, bool loop = false});
  Future<void> reactToTarget(Offset target, {double radius = 24});
  void lookAt(Offset p);
  void clearLook();
  void setProp(ThaloobProp p);
  void dispose();
}
