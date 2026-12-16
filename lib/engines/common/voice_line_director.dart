import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint, visibleForTesting;

import '../../core/audio/audio_manager.dart';

/// One planned voice line: its asset, its length, and whether it may repeat.
abstract interface class VoiceLine {
  String get path;

  /// Measured length once recorded; the planned length until then.
  Duration get duration;

  /// Played at most once per game.
  bool get once;

  /// True once the recording exists in the bundle. Until then the director
  /// waits [duration] in silence so the game plays and paces the same.
  bool get recorded;
}

/// Sequential voice playback for a game, on the shared intro-voice channel
/// of [AudioManager]: one line at a time, later requests queue in order,
/// nothing is cut off, duplicates are dropped, one-time lines never repeat.
///
/// Games gate their story on [spoke] and drive Thaloub's jaw from
/// [speaking].
class VoiceLineDirector<V extends VoiceLine> {
  VoiceLineDirector({this.tag = 'voice'});

  final String tag;

  /// Tests: replaces playback / silent waiting for every line.
  @visibleForTesting
  static Future<void> Function(VoiceLine line)? debugPlay;

  final List<V> _queue = <V>[];
  final Set<V> _requested = <V>{};
  final Set<V> finished = <V>{};
  V? now;
  int _seq = 0;

  @visibleForTesting
  final List<V> log = <V>[];

  /// True while a recorded line is audible (drives the jaw). Silent
  /// placeholders keep the mouth closed.
  bool get speaking => now != null && now!.recorded;

  bool get busy => now != null;
  bool get idle => now == null && _queue.isEmpty;

  bool spoke(V v) => finished.contains(v);
  bool requested(V v) => _requested.contains(v);

  /// Queues [v]. A line already queued is not queued twice, and by default
  /// a line that is playing right now is not repeated either. [again]: the
  /// line is wanted as a new moment even if the same line is still sounding
  /// (e.g. a letter the child just tapped, then the joined pair announced:
  /// both letters must be heard together).
  void say(V v, {bool again = false}) {
    if (v.once && _requested.contains(v)) {
      return;
    }
    if ((!again && now == v) || _queue.contains(v)) {
      return;
    }
    _requested.add(v);
    _queue.add(v);
    _pump();
  }

  void _pump() {
    if (now != null || _queue.isEmpty) {
      return;
    }
    final V v = _queue.removeAt(0);
    now = v;
    log.add(v);
    final int token = ++_seq;
    debugPrint('[$tag] line $v${v.recorded ? '' : ' (not recorded yet: silent ${v.duration.inMilliseconds} ms)'}');
    unawaited(() async {
      try {
        if (debugPlay != null) {
          await debugPlay!(v);
        } else if (v.recorded) {
          await AudioManager.instance.playIntroVoice(v.path, fallback: v.duration);
        } else {
          await Future<void>.delayed(v.duration);
        }
      } catch (_) {
        // Completion still advances below.
      }
      if (token != _seq) {
        return;
      }
      now = null;
      finished.add(v);
      _pump();
    }());
  }

  void reset() {
    _seq++;
    _queue.clear();
    _requested.clear();
    finished.clear();
    log.clear();
    now = null;
  }

  /// Drops lines still waiting in the queue; the line being spoken finishes
  /// (a child's answer makes a pending prompt or hint stale).
  void skipQueued() => _queue.clear();

  /// Stops the line and drops the queue (leaving / backgrounding).
  void stop() {
    _seq++;
    _queue.clear();
    now = null;
    AudioManager.instance.cancelIntroVoice();
  }
}
