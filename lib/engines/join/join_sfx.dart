import '../../core/audio/sfx_bank.dart';

/// Step 8 sound effects (`assets/audio/join_sfx/`, credits in CREDITS.md
/// there) plus a few already bundled with earlier steps. Levels sit well
/// below the voice (1.0); loops duck under speech.
enum JoinSfx {
  ambStream('join_sfx/join_amb_stream', .12, loop: true),
  ambWaterfall('join_sfx/join_amb_waterfall', .06, loop: true),
  ambBirds('join_sfx/join_amb_birds', .08, loop: true),
  ink('join_sfx/join_loop_ink', .3, loop: true),
  joinChime('join_sfx/join_join_chime', .5),
  sparkle('join_sfx/join_sparkle', .35),
  snap('join_sfx/join_snap', .5),
  splash('join_sfx/join_splash', .45),
  creak('join_sfx/join_creak', .4),
  step('join_sfx/join_step_plank', .3),
  harp('join_sfx/join_harp', .45),
  tap('join_sfx/join_tap_pop', .45),
  whoosh('join_sfx/join_whoosh', .35),
  scribble('join_sfx/join_scribble', .4),
  // Reused (same CC0 files, not duplicated).
  wobble('paint_sfx/paint_wrong_wobble', .3),
  hint('paint_sfx/paint_hint_twinkle', .3),
  fanfare('ma_sfx/ma_celebrate_fanfare', .45),
  confetti('ma_sfx/ma_confetti_horn', .32);

  const JoinSfx(this.file, this.volume, {this.loop = false});

  final String file;
  final double volume;
  final bool loop;

  String get path => 'assets/audio/$file.m4a';
}

/// Thin wrapper over a [SfxBank] with the step's mix levels.
class JoinMixer {
  JoinMixer({SfxBank? bank}) : bank = bank ?? SfxBank(tag: 'JoinSfx');

  final SfxBank bank;

  void play(JoinSfx s, {double gain = 1, double gap = 0}) => bank.shot(s.path, volume: s.volume * gain, gap: gap);

  void later(double secs, JoinSfx s, {double gain = 1}) => bank.later(secs, s.path, volume: s.volume * gain);

  void bed(JoinSfx s, {double gain = 1, double fade = 1.5}) => bank.loop(s.name, s.path, volume: s.volume * gain, fade: fade);

  void stopBed(JoinSfx s, {double fade = .5}) => bank.stopLoop(s.name, fade: fade);

  /// Per frame: [speaking] = a recorded line is audible; [hush] = the
  /// child's turn (a little quieter).
  void frame(double dt, {required bool speaking, bool hush = false}) {
    bank.duck = speaking ? .45 : (hush ? .7 : 1);
    bank.shotDuck = speaking ? .6 : 1;
    bank.update(dt);
  }

  void stopAll() => bank.stopAllLoops(fade: .8);

  void pause() => bank.pause();

  void resume() => bank.resume();

  void dispose() => bank.dispose();
}
