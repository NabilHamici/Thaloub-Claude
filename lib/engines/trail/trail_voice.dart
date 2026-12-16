import '../common/voice_line_director.dart';

/// Step 9 guide recordings delivered so far (filenames in
/// `assets/GamePlay7/`). Until a file is listed here its line is a silent,
/// timed slot, so the game plays and paces exactly as it will with voice.
///
/// To integrate the recordings: drop the `.m4a` files into
/// `assets/GamePlay7/`, declare the folder in pubspec, list each filename
/// here, set each line's length to the file's measured duration, and
/// generate the lip-sync table (as for step 7).
const Set<String> kTrailRecorded = <String>{
  'Trail01_Arrive.m4a',
  'Trail02_Faded.m4a',
  'Trail03_Explain.m4a',
  'Trail04_Demo.m4a',
  'Trail05_Word.m4a',
  'Trail06_YourTurn.m4a',
  'Trail07_ListenEach.m4a',
  'Trail08_Faster..m4a',
  'Trail09_Alone.m4a',
  'Trail10_FindWord.m4a',
  'Trail11_BigCanvas.m4a',
  'Trail12_Praise_1.m4a',
  'Trail13_Praise_2.m4a',
  'Trail14_FromRight.m4a',
  'Trail15_Finish.m4a',
  'Trail16_NotThis.m4a',
  'Trail17_Hint.m4a',
  'Trail18_Found.m4a',
  'Trail19_Painted.m4a',
  'Trail20_Champion.m4a',
  'Trail21_Goodbye.m4a',
};

/// Every Thaloub guide line of «مَسارُ الصَّوتِ وَالقِراءَة», in story order.
/// The letter sounds are never in these lines: the game plays the existing
/// letter recordings (`PaintSound`), and blends them itself when the child
/// reads quickly (see `TrailGame.blend`).
enum TrailVoice implements VoiceLine {
  // —— Intro ——
  /// «وَصَلْنا… إِلى تَلَّةِ القِراءَة!»
  arrive('Trail01_Arrive.m4a', 2774),

  /// «أوه… الأَلْوانُ نائِمَة!»
  faded('Trail02_Faded.m4a', 2368),

  /// «إِذا قَرَأْنا الكَلِمَة… تَسْتَيْقِظُ الأَلْوان!»
  explain('Trail03_Explain.m4a', 3435),

  /// «اُنْظُرْ: أُمَرِّرُ إِصْبَعي مِنَ اليَمينِ إِلى اليَسار… وَأَسْمَع.»
  demo('Trail04_Demo.m4a', 4800),

  /// The word itself, read by Thaloub: «رَسَمَ!»
  word('Trail05_Word.m4a', 1046, once: false),

  /// «دَوْرُك! مَرِّرْ إِصْبَعَكَ عَلى الكَلِمَة.»
  yourTurn('Trail06_YourTurn.m4a', 2944),

  // —— Round prompts ——
  /// Round 1: «مَرِّرْ إِصْبَعَكَ… وَاسْمَعْ كُلَّ صَوْت!»
  listenEach('Trail07_ListenEach.m4a', 3136, once: false),

  /// Round 2: «الآنَ أَسْرَعَ قَليلًا… لِتَتَّصِلَ الأَصْوات!»
  faster('Trail08_Faster..m4a', 4139, once: false),

  /// Round 3: «هَلْ تَقْرَؤُها وَحْدَك؟»
  alone('Trail09_Alone.m4a', 2027, once: false),

  /// Round 4: «أَيْنَ كَلِمَةُ رَسَمَ؟ مَرِّرْ إِصْبَعَكَ وَاسْمَع.»
  findWord('Trail10_FindWord.m4a', 4075, once: false),

  /// Round 5: «هَيّا نَقْرَأُ الكَلِمَةَ عَلى اللَّوْحَةِ الكَبيرَة!»
  bigCanvas('Trail11_BigCanvas.m4a', 3350, once: false),

  // —— Feedback ——
  /// «أَحْسَنْت! قَرَأْتَ: رَسَمَ!»
  praise1('Trail12_Praise_1.m4a', 2816, once: false),

  /// «رائِع… الأَلْوانُ تَسْتَيْقِظ!»
  praise2('Trail13_Praise_2.m4a', 2432, once: false),

  /// Slid the wrong way: «مِنَ اليَمينِ… إِلى اليَسار!»
  fromRight('Trail14_FromRight.m4a', 2454, once: false),

  /// Stopped half-way: «أَكْمِلْ إِلى آخِرِ الكَلِمَة!»
  finish('Trail15_Finish.m4a', 2006, once: false),

  /// Round 4, another card: «اسْمَعْ… هٰذِهِ لَيْسَتْ رَسَمَ.»
  notThis('Trail16_NotThis.m4a', 2091, once: false),

  /// After a quiet spell: «اُنْظُرْ… هٰكَذا!»
  hint('Trail17_Hint.m4a', 1814, once: false),

  /// Round 4 found: «وَجَدْتَها! هٰذِهِ رَسَمَ!»
  found('Trail18_Found.m4a', 2710),

  // —— Finale ——
  /// The canvas paints itself: «رَسَمَ… ثَعْلوبُ رَسَمَ لَوْحَةً!»
  painted('Trail19_Painted.m4a', 2603),

  /// «أَنْتَ قارِئٌ رائِع! مِنَ السَّماعِ… إِلى القِراءَة!»
  champion('Trail20_Champion.m4a', 3648),

  /// «شُكْرًا يا صَديقي… إِلى اللِّقاء!»
  goodbye('Trail21_Goodbye.m4a', 2816);

  const TrailVoice(this.file, this.ms, {this.once = true});

  final String file;
  final int ms;
  @override
  final bool once;

  @override
  String get path => 'assets/GamePlay7/$file';

  @override
  Duration get duration => Duration(milliseconds: ms);

  @override
  bool get recorded => kTrailRecorded.contains(file);
}
