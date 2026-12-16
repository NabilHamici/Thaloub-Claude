import 'dart:ui' show Color;

import '../../app/theme/app_colors.dart';
import '../common/voice_line_director.dart';

/// The 22 Step 7 guide recordings in `assets/GamePlay5/` (delivered
/// 2026-12-12). Each line's length below is the file's measured duration
/// (ffprobe, rounded up), so the voice channel never gives up on a line
/// before it ends. A line whose file is missing would fall back to a silent,
/// timed slot.
///
/// Note: line 9's file is named `Paint09_Find_2..m4a` (double dot) as
/// delivered; it is referenced exactly so (not renamed).
const Set<String> kPaintRecorded = <String>{
  'Paint01_Pull.m4a',
  'Paint02_Phew.m4a',
  'Paint03_Explain.m4a',
  'Paint04_Meet.m4a',
  'Paint05_Demo.m4a',
  'Paint06_Found.m4a',
  'Paint07_YourTurn.m4a',
  'Paint08_Find_1.m4a',
  'Paint09_Find_2..m4a',
  'Paint10_Find_3.m4a',
  'Paint11_Good_1.m4a',
  'Paint12_Good_2.m4a',
  'Paint13_Good_3.m4a',
  'Paint14_NotThis.m4a',
  'Paint15_OnlyOne.m4a',
  'Paint16_Hint.m4a',
  'Paint17_Stage2.m4a',
  'Paint18_Stage3.m4a',
  'Paint19_Done.m4a',
  'Paint20_Alive.m4a',
  'Paint21_Champion.m4a',
  'Paint22_Goodbye.m4a',
};

/// Every Thaloub guide line of «لَوْحَةُ ثَعْلوب السِّحْرِيَّة» (intro + game),
/// in the order the story first uses them. Lengths are the planned maximum
/// until the recordings exist.
enum PaintVoice implements VoiceLine {
  // —— Intro ——
  /// Hauling the heavy board, at the first stall: «هَيّا… هَيّا! ثَقيلَةٌ جِدًّا!».
  pull('Paint01_Pull.m4a', 3094),

  /// Flopped down, exhausted: «أوووف… كانَتْ ثَقيلَة!».
  phew('Paint02_Phew.m4a', 1920),

  /// Back on his feet, to the child: «اُنْظُرْ! هٰذِهِ لَوْحَتي السِّحْرِيَّة…
  /// نَرْسُمُ عَلَيْها بِالأَصْوات!».
  explain('Paint03_Explain.m4a', 4374),

  /// Three bubbles rise from the pot: «تَعالَ نَسْمَعُ الفُقاعات…»
  /// (then each plays its sound: رَ… سَ… مَ).
  meet('Paint04_Meet.m4a', 1878),

  /// The demonstration: «سَأُريكَ كَيْفَ نَلْعَب… أَيْنَ الحَرْفُ الَّذي يَقولُ…»
  /// (then the سَ recording).
  demo('Paint05_Demo.m4a', 3648),

  /// He has tapped سَ himself: «وَجَدْتُها!».
  found('Paint06_Found.m4a', 1195),

  /// After the board's magic burst: «الآنَ دَوْرُك! اِسْمَعْ جَيِّدًا… وَالْمَسِ الفُقاعَةَ الصَّحيحَة.».
  yourTurn('Paint07_YourTurn.m4a', 4566),

  // —— Round prompts (each followed at once by the letter recording; the
  // line itself never says the sound) ——
  /// «أَيْنَ الحَرْفُ الَّذي يَقولُ…» (rounds 1 and 4).
  find1('Paint08_Find_1.m4a', 1792, once: false),

  /// «اِلْمَسِ الفُقاعَةَ الَّتي تَقولُ…» (rounds 2 and 5).
  find2('Paint09_Find_2..m4a', 1942, once: false),

  /// «أُريدُ الحَرْفَ…» (rounds 3 and 6).
  find3('Paint10_Find_3.m4a', 1302, once: false),

  // —— Correct (after the letter recording is heard again) ——
  /// «أَحْسَنْت!» / «رائِع!» / «مُمْتاز!» (rounds 1+4, 2+5, 3+6).
  good1('Paint11_Good_1.m4a', 1067, once: false),
  good2('Paint12_Good_2.m4a', 1046, once: false),
  good3('Paint13_Good_3.m4a', 1174, once: false),

  /// Wrong bubble (after it said its own sound), before the target sound:
  /// «هٰذا صَوْتٌ آخَر… نَحْنُ نُريدُ…».
  wrong('Paint14_NotThis.m4a', 2880, once: false),

  /// After two wrong tries only the right bubble stays: «هٰذِهِ هِيَ! اِسْمَعْ…»
  /// (then the target sound).
  onlyOne('Paint15_OnlyOne.m4a', 1942, once: false),

  /// Hint after hesitation: «اُنْظُرْ هُنا… اِسْمَعْ…» (then the target sound).
  hint('Paint16_Hint.m4a', 1771, once: false),

  // —— Stages ——
  /// «الآنَ… ثَلاثُ فُقاعات!»
  stage2('Paint17_Stage2.m4a', 2624),

  /// «الآنَ كُلُّ الفُقاعاتِ بِلَوْنٍ واحِد… اِسْمَعْ جَيِّدًا!»
  stage3('Paint18_Stage3.m4a', 4971),

  // —— Finale ——
  /// «اِكْتَمَلَتِ اللَّوْحَة!»
  done('Paint19_Done.m4a', 1558),

  /// «اُنْظُرْ… اللَّوْحَةُ تَتَحَرَّك!»
  alive('Paint20_Alive.m4a', 2646),

  /// «أَنْتَ بَطَلُ الأَصْوات! اِسْمَعِ الحُروفَ تُغَنّي…» (then رَ، سَ، مَ play).
  champion('Paint21_Champion.m4a', 3179),

  /// «إِلى اللِّقاءِ في الخُطْوَةِ التّالِيَة!»
  goodbye('Paint22_Goodbye.m4a', 2582);

  const PaintVoice(this.file, this.ms, {this.once = true});

  final String file;
  final int ms;
  @override
  final bool once;

  @override
  String get path => 'assets/GamePlay5/$file';

  @override
  Duration get duration => Duration(milliseconds: ms);

  @override
  bool get recorded => kPaintRecorded.contains(file);
}

/// The three fatha sounds, reusing the recordings of the earlier steps
/// (measured lengths). These are real audio from day one.
enum PaintSound implements LetterSoundLine {
  ra('assets/GamePlay1/LetterRA.m4a', 1046),
  sa('assets/GamePlay2/LetterSA.m4a', 1046),
  ma('assets/GamePlay4/MaIntro04_Ma_1.m4a', 1046);

  const PaintSound(this.path, this.ms);

  @override
  final String path;
  final int ms;

  @override
  Duration get duration => Duration(milliseconds: ms);

  @override
  bool get once => false;

  @override
  bool get recorded => true;
}

/// A letter of an activity: its glyph (with fatha), sound and colours.
///
/// The three letters of FTH-01 are built in ([ra], [sa], [ma]). A content
/// pack may define other letters (DATA-01, PDF p5, p26): they are created
/// with [PaintLetter.define] from the pack's `letters` table and found again
/// by id with [byName]. Two letters are equal when their ids are equal.
class PaintLetter {
  const PaintLetter._(this.name, this.glyph, this.sound, this.color, this.deep, this.fathaAt);

  static const PaintLetter ra = PaintLetter._('ra', 'رَ', PaintSound.ra, AppColors.letterRa, AppColors.letterRaDeep, (dx: .13, dy: -.44));
  static const PaintLetter sa = PaintLetter._('sa', 'سَ', PaintSound.sa, AppColors.letterSin, AppColors.letterSinDeep, (dx: .2, dy: -.34));
  static const PaintLetter ma = PaintLetter._('ma', 'مَ', PaintSound.ma, AppColors.letterMim, AppColors.letterMimDeep, (dx: .1, dy: -.46));

  /// The built-in letters of FTH-01, in teaching order.
  static const List<PaintLetter> builtIn = <PaintLetter>[ra, sa, ma];

  static final Map<String, PaintLetter> _defined = <String, PaintLetter>{};

  /// Every letter known now: the built-in three, then pack-defined ones.
  static List<PaintLetter> get values => <PaintLetter>[...builtIn, ..._defined.values];

  /// The letter with id [name] (built in or defined by a loaded pack).
  static PaintLetter byName(String name) {
    for (final PaintLetter l in builtIn) {
      if (l.name == name) {
        return l;
      }
    }
    final PaintLetter? l = _defined[name];
    if (l == null) {
      throw ArgumentError.value(name, 'name', 'unknown letter');
    }
    return l;
  }

  /// A letter from a content pack. A built-in id with the same glyph and
  /// recording returns the built-in letter itself, so the shipped journey
  /// plays exactly as before. Any other letter is registered by id.
  static PaintLetter define({
    required String name,
    required String glyph,
    required String audioPath,
    required int audioMs,
    required Color color,
    required Color deep,
  }) {
    for (final PaintLetter l in builtIn) {
      if (l.name == name && l.glyph == glyph && l.sound.path == audioPath) {
        return l;
      }
    }
    final PaintLetter made = PaintLetter._(name, glyph, PackLetterSound(audioPath, audioMs), color, deep, (dx: .15, dy: -.42));
    _defined[name] = made;
    return made;
  }

  /// Stable id (`ra`, `sa`, `ma`, or the pack's id).
  final String name;

  /// With its fatha (text, logs).
  final String glyph;

  /// The bare letter (the fatha is drawn on top, bigger and clearer).
  String get base => glyph.substring(0, 1);

  /// Where the fatha sits over the bare glyph, in font-size units from the
  /// glyph box centre: over the letter's start (its right side).
  final ({double dx, double dy}) fathaAt;
  final LetterSoundLine sound;
  final Color color, deep;

  @override
  bool operator ==(Object other) => other is PaintLetter && other.name == name;

  @override
  int get hashCode => name.hashCode;

  @override
  String toString() => 'PaintLetter.$name';
}

/// A letter recording (built in or named by a pack).
abstract interface class LetterSoundLine implements VoiceLine {}

/// A pack letter's recording (PDF p26 AssetManifest path).
class PackLetterSound implements LetterSoundLine {
  PackLetterSound(this.path, this.ms);

  @override
  final String path;
  final int ms;

  @override
  Duration get duration => Duration(milliseconds: ms);

  @override
  bool get once => false;

  @override
  bool get recorded => path.isNotEmpty;

  @override
  bool operator ==(Object other) => other is PackLetterSound && other.path == path;

  @override
  int get hashCode => path.hashCode;
}
