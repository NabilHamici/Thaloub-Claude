import '../../core/audio/audio_manager.dart';
import '../../core/audio/sfx_bank.dart';
import 'fox_actor.dart';
import 'fox_fx.dart';

/// Thaloub's own sound effects (CC0, `assets/audio/thaloub_sfx/CREDITS.md`).
abstract final class ThaloubSfx {
  static const String _d = 'assets/audio/thaloub_sfx';
  static const String jump = '$_d/fox_jump.m4a';
  static const String landSoft = '$_d/fox_land_soft.m4a';
  static const String landBig = '$_d/fox_land_big.m4a';
  static const String fall = '$_d/fox_fall.m4a';
  static const String bonk = '$_d/fox_bonk.m4a';
  static const String dizzy = '$_d/fox_dizzy.m4a';
  static const String whoosh = '$_d/fox_whoosh.m4a';
  static const String poof = '$_d/fox_poof.m4a';
  static const String sparkle = '$_d/fox_sparkle.m4a';
  static const String celebrate = '$_d/fox_celebrate.m4a';
  static const String step = '$_d/fox_step.m4a';

  static const List<String> all = <String>[jump, landSoft, landBig, fall, bonk, dizzy, whoosh, poof, sparkle, celebrate, step];
}

/// Character foley: listens to the actor's physical moments and effects
/// and plays a short, matching sound on the same frame.
///
/// * take-off → a light cartoon jump (a flip → a whoosh);
/// * a trip (a bonk, then he leaves the ground) → bonk, then a falling
///   swanee whistle instead of the jump sound;
/// * landing → nothing for tiny settles, a soft thump, or (a fall, a big
///   drop) a cartoon thud;
/// * dizzy stars → dizzy whistle; a poof → poof; sparkles, hearts, an idea
///   → a sparkle; confetti → a short celebration chime;
/// * footsteps (opt-in) → one soft step per plant.
///
/// Speech always wins: nothing plays while Thaloub speaks a line, nor just
/// after any letter / voice recording starts ([AudioManager.voiceStartedWithin]),
/// and all levels sit well below the voice. Silent when sound is off.
class ThaloubFoley {
  ThaloubFoley(this.actor, this.fx, {this.steps = false, SfxBank? bank})
      : bank = bank ?? SfxBank(tag: 'ThaloubFoley', pool: 4) {
    actor.onFoley = _onFoley;
    fx.onEvent = _onFx;
    if (steps) {
      actor.loco.onPlant ??= _onPlant;
    }
  }

  final FoxActor actor;
  final FoxFx fx;
  final bool steps;
  final SfxBank bank;

  /// Seconds since the last bonk (a take-off right after one is a trip).
  double _sinceBonk = 99;

  /// Set while the host seeks / settles (frame grabs): no sound.
  bool muted = false;

  /// Every sound requested, in order (tests, the simulator log).
  List<String> get log => bank.log;

  static const Duration _voiceGuard = Duration(milliseconds: 900);

  bool get _quiet => muted || actor.speaking || AudioManager.instance.voiceStartedWithin(_voiceGuard);

  void _shot(String path, double volume, {double gap = 0}) {
    if (_quiet) {
      return;
    }
    bank.shot(path, volume: volume, gap: gap);
  }

  void _onFoley(String event, double v) {
    switch (event) {
      case 'jump':
        if (_sinceBonk < 0.35) {
          // He tripped: the fall, not a hop.
          _shot(ThaloubSfx.fall, .55, gap: .5);
        } else {
          _shot(ThaloubSfx.jump, v < 6 ? .32 : .5, gap: .18);
        }
      case 'flip':
        _shot(ThaloubSfx.whoosh, .45, gap: .3);
      case 'land':
        if (v < .22) {
          return;
        }
        if (v >= .75 || _sinceBonk < 2.5) {
          _shot(ThaloubSfx.landBig, .62, gap: .2);
        } else {
          _shot(ThaloubSfx.landSoft, .25 + .4 * v, gap: .15);
        }
    }
  }

  void _onFx(String kind) {
    switch (kind) {
      case 'bang':
        _sinceBonk = 0;
        _shot(ThaloubSfx.bonk, .5, gap: .4);
      case 'dizzy':
        _shot(ThaloubSfx.dizzy, .38, gap: 1.2);
      case 'puff':
        _shot(ThaloubSfx.poof, .3, gap: .5);
      case 'spark':
      case 'bulb':
        _shot(ThaloubSfx.sparkle, .32, gap: .6);
      case 'hearts':
        _shot(ThaloubSfx.sparkle, .22, gap: .8);
      case 'confetti':
        _shot(ThaloubSfx.celebrate, .4, gap: 1.2);
    }
  }

  /// A take-off the host game drives itself (its own physics, e.g. the
  /// runner's tap-to-jump) — the same sound as a scripted jump.
  void takeoff([double height = 8]) => _onFoley('jump', height);

  void _onPlant(String foot) {
    _shot(ThaloubSfx.step, foot == 'L' ? .22 : .18, gap: .12);
  }

  /// Call every frame with the actor's dt.
  void update(double dt) {
    _sinceBonk += dt;
    // `actor.reset()` makes a new gait: re-attach the footstep hook.
    if (steps && actor.loco.onPlant == null) {
      actor.loco.onPlant = _onPlant;
    }
    bank.update(dt);
  }

  void dispose() {
    if (actor.onFoley == _onFoley) {
      actor.onFoley = null;
    }
    if (fx.onEvent == _onFx) {
      fx.onEvent = null;
    }
    if (actor.loco.onPlant == _onPlant) {
      actor.loco.onPlant = null;
    }
    bank.dispose();
  }
}
