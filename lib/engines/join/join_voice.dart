import '../common/voice_line_director.dart';

/// Step 8 guide recordings delivered so far (filenames in
/// `assets/GamePlay6/`). Until a file is listed here its line is a silent,
/// timed slot, so the game plays and paces exactly as it will with voice.
///
/// To integrate the recordings: drop the `.m4a` files into
/// `assets/GamePlay6/`, declare the folder in pubspec, list each filename
/// here, set each line's length to the file's measured duration, and
/// generate the lip-sync table (as for step 7).
const Set<String> kJoinRecorded = <String>{
  'Join01_Hurry.m4a',
  'Join02_Broken.m4a',
  'Join03_Qalam.m4a',
  'Join04_Explain.m4a',
  'Join05_DemoJoin.m4a',
  'Join06_DemoJoined.m4a',
  'Join07_DemoTry.m4a',
  'Join08_RaAlone.m4a',
  'Join09_YourTurn.m4a',
  'Join10_Connect.m4a',
  'Join11_TryIt.m4a',
  'Join12_Choose.m4a',
  'Join13_Word.m4a',
  'Join14_Joined_1.m4a',
  'Join15_Joined_2.m4a',
  'Join16_RaDiscovery.m4a',
  'Join17_NotThese.m4a',
  'Join18_Hint.m4a',
  'Join19_Rasama.m4a',
  'Join20_Bridge.m4a',
  'Join21_Goodbye.m4a',
};

/// Every Thaloub guide line of «جِسْرُ الحُروف» (intro + game), in the order
/// the story first uses them. Lengths are the measured recordings (ms,
/// rounded up). The letter sounds themselves are never in these lines:
/// the game plays the existing letter recordings (see `PaintSound`).
enum JoinVoice implements VoiceLine {
  // —— Intro ——
  /// Running in with his rolled-up painting: «هَيّا… إِلى تَلَّةِ القِراءَة!».
  hurry('Join01_Hurry.m4a', 2667),

  /// The old bridge has just collapsed: «أوه! الجِسْرُ انْكَسَر!».
  broken('Join02_Broken.m4a', 2134),

  /// He spots the glowing reed pen: «اُنْظُرْ… قَلَمٌ سِحْرِيّ!».
  qalam('Join03_Qalam.m4a', 2240),

  /// Pen in paw, to the child: «الحُروفُ الَّتي تُمْسِكُ بِأَيْدي بَعْضِها… تَصْنَعُ جِسْرًا!».
  explain('Join04_Explain.m4a', 4288),

  /// Before the demonstration join: «سَأَصِلُ هٰذَيْنِ الحَرْفَيْن… اُنْظُرْ!».
  demoJoin('Join05_DemoJoin.m4a', 3179),

  /// The demo pair has fused into a plank: «اِتَّصَلا! صارا قِطْعَةً مِنَ الجِسْر!».
  demoJoined('Join06_DemoJoined.m4a', 2987),

  /// Before trying رَ → سَ: «وَالآن… هٰذانِ الحَرْفان!».
  demoTry('Join07_DemoTry.m4a', 2432),

  /// After the link snapped and he nearly fell in: «أوه! رَ لا يُمْسِكُ بِيَدِ الحَرْفِ الَّذي بَعْدَه!».
  raAlone('Join08_RaAlone.m4a', 4096),

  /// «دَوْرُك! اِسْحَبِ الحِبْرَ مِنْ حَرْفٍ إِلى الحَرْفِ الَّذي بَعْدَه.».
  yourTurn('Join09_YourTurn.m4a', 4267),

  // —— Round prompts ——
  /// Rounds 1 and 2: «صِلْ بَيْنَ الحَرْفَيْن!».
  connect('Join10_Connect.m4a', 1878, once: false),

  /// Round 3 (the experiment): «هَلْ يَتَّصِلانِ؟ جَرِّبْ!».
  tryIt('Join11_TryIt.m4a', 1920, once: false),

  /// Round 4 (the choice): «أَيُّ حَرْفَيْنِ يُمْسِكانِ بِالأَيْدي؟».
  choose('Join12_Choose.m4a', 2283, once: false),

  /// Round 5 (the word): «هَيّا نَبْني الكَلِمَةَ الأَخيرَة!».
  word('Join13_Word.m4a', 1984, once: false),

  // —— Feedback ——
  /// A link holds (rounds 1, 4): «اِتَّصَلا!».
  joined1('Join14_Joined_1.m4a', 1046, once: false),

  /// A link holds (rounds 2, 5): «رائِع… أَمْسَكا بِالأَيْدي!».
  joined2('Join15_Joined_2.m4a', 2539, once: false),

  /// Round 3, after the link snaps (a discovery, not a mistake):
  /// «صَحيح! رَ لا يَتَّصِلُ بِما بَعْدَه.».
  raDiscovery('Join16_RaDiscovery.m4a', 3350),

  /// A link that can't hold, in rounds 4–5: «هٰذانِ لا يَتَّصِلان… جَرِّبْ غَيْرَهُما!».
  notThese('Join17_NotThese.m4a', 3264, once: false),

  /// After a quiet spell: «اُنْظُرْ… مِنْ هُنا… إِلى هُنا!».
  hint('Join18_Hint.m4a', 2368, once: false),

  // —— Finale ——
  /// The last word has formed: «رَسَمَ!».
  rasama('Join19_Rasama.m4a', 1024),

  /// The bridge is complete: «اكْتَمَلَ الجِسْر! هَيّا نَعْبُر!».
  bridge('Join20_Bridge.m4a', 2155),

  /// On the far bank, waving: «شُكْرًا لَكَ! إِلى اللِّقاءِ عَلى تَلَّةِ القِراءَة!».
  goodbye('Join21_Goodbye.m4a', 3926);

  const JoinVoice(this.file, this.ms, {this.once = true});

  final String file;
  final int ms;
  @override
  final bool once;

  @override
  String get path => 'assets/GamePlay6/$file';

  @override
  Duration get duration => Duration(milliseconds: ms);

  @override
  bool get recorded => kJoinRecorded.contains(file);
}
