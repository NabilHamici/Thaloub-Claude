import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'audio_manager.dart';

/// A game's own sound-effect channels: a small pool of one-shot players
/// (so quick effects overlap instead of cutting each other off) plus named
/// looping ambience beds whose volumes glide toward a target every frame.
///
/// Speech always wins: [duck] scales every loop (games set it while a voice
/// line is audible), and the mix levels are chosen well below the voice.
///
/// Independent of the voice, music and UI channels of [AudioManager], and
/// silent while [AudioManager.enabled] is off. Call [update] every frame and
/// [dispose] when leaving; nothing keeps playing after that.
class SfxBank {
  SfxBank({this.tag = 'sfx', int pool = 6}) : _pool = List<AudioPlayer?>.filled(pool, null);

  final String tag;

  /// Tests: replaces all audio I/O. Receives every one-shot and loop change.
  @visibleForTesting
  static void Function(String event, String path, double volume)? debugHook;

  /// Everything requested, in order: `shot:<file>`, `loop:<key>`,
  /// `stop:<key>` (tests and the simulator log read this).
  final List<String> log = <String>[];

  final List<AudioPlayer?> _pool;
  int _next = 0;
  final Map<String, _Loop> _loops = <String, _Loop>{};
  final Map<String, double> _lastShot = <String, double>{};
  final List<(double, String, double)> _due = <(double, String, double)>[];
  double _clock = 0;
  bool _closed = false;
  bool _paused = false;

  /// Multiplies every loop's volume (1 = full, lower while someone speaks).
  double duck = 1;

  /// Multiplies one-shot volumes (lower while a voice line is audible, so
  /// speech always stays on top).
  double shotDuck = 1;
  double _duckNow = 1;

  static bool get _underTest => !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  /// No real players in tests (or when the audio hooks are stubbed).
  bool get _noIo => debugHook != null || AudioManager.instance.ioStubbed || _underTest;

  static String _name(String path) => path.split('/').last.split('.').first;
  static String _src(String path) => path.replaceFirst('assets/', '');

  /// Plays one effect. [gap] drops repeats of the same file closer than that
  /// many seconds (keeps rapid events from turning into a machine-gun).
  void shot(String path, {double volume = 1, double gap = 0}) {
    if (_closed || _paused || !AudioManager.instance.enabled || volume <= 0) {
      return;
    }
    final double? last = _lastShot[path];
    if (gap > 0 && last != null && _clock - last < gap) {
      return;
    }
    _lastShot[path] = _clock;
    final double v = (volume * shotDuck).clamp(0.0, 1.0);
    log.add('shot:${_name(path)}');
    if (_noIo) {
      debugHook?.call('shot', path, v);
      return;
    }
    final int i = _next;
    _next = (_next + 1) % _pool.length;
    final AudioPlayer p = _pool[i] ??= AudioPlayer();
    if (kDebugMode) {
      debugPrint('[$tag] sfx ${_name(path)} vol ${v.toStringAsFixed(2)} t ${_clock.toStringAsFixed(2)}');
    }
    unawaited(() async {
      try {
        await p.stop();
        await p.play(AssetSource(_src(path)), volume: v);
      } catch (e) {
        debugPrint('[$tag] sfx ${_name(path)} failed: $e');
      }
    }());
  }

  /// Plays [path] [seconds] later on the game clock (advanced by [update],
  /// so it pauses with the game and is dropped if the bank closes first).
  void later(double seconds, String path, {double volume = 1}) {
    if (!_closed) {
      _due.add((_clock + seconds, path, volume));
    }
  }

  /// Starts (or retargets) the looping bed [key]. It fades in over [fade] s.
  void loop(String key, String path, {required double volume, double fade = .8}) {
    if (_closed) {
      return;
    }
    final _Loop? have = _loops[key];
    if (have != null && have.path == path && !have.stopping) {
      have.target = volume;
      have.rate = 1 / math.max(.05, fade);
      return;
    }
    final _Loop l = _Loop(path)
      ..target = volume
      ..rate = 1 / math.max(.05, fade);
    _loops[key] = l;
    log.add('loop:$key');
    if (have != null) {
      have.dispose(_noIo);
    }
  }

  /// Changes a running loop's level; it glides there over [fade] s.
  void level(String key, double volume, {double fade = .5}) {
    final _Loop? l = _loops[key];
    if (l == null || l.stopping) {
      return;
    }
    l.target = volume;
    l.rate = 1 / math.max(.05, fade);
  }

  bool playing(String key) => _loops[key] != null && !_loops[key]!.stopping;

  double levelOf(String key) => _loops[key]?.current ?? 0;

  /// Fades the loop out over [fade] s, then releases it.
  void stopLoop(String key, {double fade = .6}) {
    final _Loop? l = _loops[key];
    if (l == null || l.stopping) {
      return;
    }
    l.stopping = true;
    l.target = 0;
    l.rate = 1 / math.max(.05, fade);
    log.add('stop:$key');
    if (kDebugMode && !_noIo) {
      debugPrint('[$tag] loop fade-out $key');
    }
  }

  void stopAllLoops({double fade = .6}) {
    for (final String k in _loops.keys.toList()) {
      stopLoop(k, fade: fade);
    }
  }

  /// Per-frame: glides loop volumes and the duck, starts and releases players.
  void update(double dt) {
    if (_closed) {
      return;
    }
    _clock += dt;
    if (_due.isNotEmpty) {
      final List<(double, String, double)> now = _due.where(((double, String, double) d) => d.$1 <= _clock).toList();
      _due.removeWhere(((double, String, double) d) => d.$1 <= _clock);
      for (final (double, String, double) d in now) {
        shot(d.$2, volume: d.$3);
      }
    }
    _duckNow += (duck - _duckNow).clamp(-dt * 3, dt * 3);
    final bool on = AudioManager.instance.enabled && !_paused;
    for (final MapEntry<String, _Loop> e in _loops.entries.toList()) {
      final _Loop l = e.value;
      final double step = l.rate * dt * math.max(.05, math.max(l.target, l.current));
      l.current += (l.target - l.current).clamp(-step, step);
      if ((l.target - l.current).abs() < .004) {
        l.current = l.target;
      }
      if (l.stopping && l.current <= 0) {
        l.dispose(_noIo);
        _loops.remove(e.key);
        continue;
      }
      final double want = on ? (l.current * _duckNow).clamp(0.0, 1.0) : 0;
      if (!l.started && want > 0) {
        l.start(want, _noIo, tag);
      } else if (l.started && (want - l.applied).abs() > .01) {
        l.setVolume(want, _noIo);
      }
    }
  }

  /// App backgrounded: silence everything, keep the state.
  void pause() {
    _paused = true;
    for (final _Loop l in _loops.values) {
      l.setVolume(0, _noIo);
    }
    for (final AudioPlayer? p in _pool) {
      _stop(p);
    }
  }

  void resume() => _paused = false;

  /// Stops and releases every player. The bank can't be used afterwards.
  void dispose() {
    if (_closed) {
      return;
    }
    _closed = true;
    _due.clear();
    for (final _Loop l in _loops.values) {
      l.dispose(_noIo);
    }
    _loops.clear();
    for (int i = 0; i < _pool.length; i++) {
      final AudioPlayer? p = _pool[i];
      _pool[i] = null;
      if (p != null) {
        unawaited(() async {
          try {
            await p.stop();
            await p.dispose();
          } catch (_) {}
        }());
      }
    }
    debugHook?.call('dispose', '', 0);
  }

  bool get closed => _closed;

  static void _stop(AudioPlayer? p) {
    if (p == null) {
      return;
    }
    unawaited(() async {
      try {
        await p.stop();
      } catch (_) {}
    }());
  }
}

class _Loop {
  _Loop(this.path);
  final String path;
  double target = 0, current = 0, rate = 1, applied = -1;
  bool stopping = false, started = false;
  AudioPlayer? _p;

  void start(double v, bool noIo, String tag) {
    started = true;
    applied = v;
    if (noIo) {
      SfxBank.debugHook?.call('loop', path, v);
      return;
    }
    final AudioPlayer p = _p = AudioPlayer();
    if (kDebugMode) {
      debugPrint('[$tag] loop start ${SfxBank._name(path)} vol ${v.toStringAsFixed(2)}');
    }
    unawaited(() async {
      try {
        await p.setReleaseMode(ReleaseMode.loop);
        await p.play(AssetSource(SfxBank._src(path)), volume: v);
      } catch (e) {
        debugPrint('[$tag] loop ${SfxBank._name(path)} failed: $e');
      }
    }());
  }

  void setVolume(double v, bool noIo) {
    applied = v;
    if (noIo) {
      SfxBank.debugHook?.call('level', path, v);
      return;
    }
    final AudioPlayer? p = _p;
    if (p == null) {
      return;
    }
    unawaited(() async {
      try {
        await p.setVolume(v);
      } catch (_) {}
    }());
  }

  void dispose(bool noIo) {
    stopping = true;
    final AudioPlayer? p = _p;
    _p = null;
    if (noIo || p == null) {
      return;
    }
    unawaited(() async {
      try {
        await p.stop();
        await p.dispose();
      } catch (_) {}
    }());
  }
}
