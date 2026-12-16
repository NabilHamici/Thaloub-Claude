import '../../core/audio/sfx_bank.dart';

/// Step 9 sound effects: original ones in `assets/audio/trail_sfx/`
/// (credits there) plus CC0 effects already bundled with steps 6–8.
enum TrailSfx {
  note1('trail_sfx/trail_note_1', .32),
  note2('trail_sfx/trail_note_2', .32),
  note3('trail_sfx/trail_note_3', .32),
  chord('trail_sfx/trail_word_chord', .42),
  wash('trail_sfx/trail_color_wash', .5),
  // Reused.
  ambMeadow('paint_sfx/paint_amb_meadow', .10, loop: true),
  ambBirds('join_sfx/join_amb_birds', .07, loop: true),
  ambStream('join_sfx/join_amb_stream', .05, loop: true),
  step('join_sfx/join_step_plank', .28),
  stepGrass('paint_sfx/paint_step_grass', .26),
  tap('join_sfx/join_tap_pop', .42),
  sparkle('join_sfx/join_sparkle', .35),
  harp('join_sfx/join_harp', .45),
  whoosh('join_sfx/join_whoosh', .32),
  hint('paint_sfx/paint_hint_twinkle', .3),
  wobble('paint_sfx/paint_wrong_wobble', .3),
  brush('paint_sfx/paint_brush', .4),
  splat('paint_sfx/paint_splat', .4),
  reveal('paint_sfx/paint_reveal_harp', .45),
  complete('paint_sfx/paint_complete_harp', .45),
  fanfare('ma_sfx/ma_celebrate_fanfare', .45),
  confetti('ma_sfx/ma_confetti_horn', .32);

  const TrailSfx(this.file, this.volume, {this.loop = false});

  final String file;
  final double volume;
  final bool loop;

  String get path => 'assets/audio/$file.m4a';
}

/// Thin wrapper over a [SfxBank] with the step's mix levels.
class TrailMixer {
  TrailMixer({SfxBank? bank}) : bank = bank ?? SfxBank(tag: 'TrailSfx');

  final SfxBank bank;

  void play(TrailSfx s, {double gain = 1, double gap = 0}) => bank.shot(s.path, volume: s.volume * gain, gap: gap);

  void later(double secs, TrailSfx s, {double gain = 1}) => bank.later(secs, s.path, volume: s.volume * gain);

  /// Any bundled file as a one-shot (the letter recordings, when the game
  /// blends them into a word).
  void file(String path, {double volume = 1, double secs = 0}) => secs <= 0 ? bank.shot(path, volume: volume) : bank.later(secs, path, volume: volume);

  void bed(TrailSfx s, {double gain = 1, double fade = 1.5}) => bank.loop(s.name, s.path, volume: s.volume * gain, fade: fade);

  void stopBed(TrailSfx s, {double fade = .5}) => bank.stopLoop(s.name, fade: fade);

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
