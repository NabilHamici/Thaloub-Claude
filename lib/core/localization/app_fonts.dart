import 'package:material_ui/material_ui.dart';

/// Bundled OFL Arabic font families (offline; no network loading).
///
/// M0.1 keeps every candidate in the repo for QA. Product picks are recorded
/// in `docs/decisions.md` after the font table.
abstract final class AppFonts {
  /// Temporary product defaults until M0.1 recommendation is accepted.
  static const String display = 'BalooBhaijaan2';
  static const String ui = 'Cairo';

  static const List<FontCandidate> candidates = <FontCandidate>[
    FontCandidate(
      family: 'Cairo',
      label: 'Cairo',
      roleHint: 'UI candidate',
      licenceFile: 'assets/fonts/OFL-Cairo.txt',
    ),
    FontCandidate(
      family: 'ReemKufi',
      label: 'Reem Kufi',
      roleHint: 'display (under review)',
      licenceFile: 'assets/fonts/OFL-ReemKufi.txt',
    ),
    FontCandidate(
      family: 'BalooBhaijaan2',
      label: 'Baloo Bhaijaan 2',
      roleHint: 'display candidate',
      licenceFile: 'assets/fonts/OFL-BalooBhaijaan2.txt',
    ),
    FontCandidate(
      family: 'Tajawal',
      label: 'Tajawal',
      roleHint: 'UI candidate',
      licenceFile: 'assets/fonts/OFL-Tajawal.txt',
    ),
    FontCandidate(
      family: 'ReadexPro',
      label: 'Readex Pro',
      roleHint: 'UI candidate',
      licenceFile: 'assets/fonts/OFL-ReadexPro.txt',
    ),
    FontCandidate(
      family: 'NotoKufiArabic',
      label: 'Noto Kufi Arabic',
      roleHint: 'display candidate',
      licenceFile: 'assets/fonts/OFL-NotoKufiArabic.txt',
    ),
    FontCandidate(
      family: 'NotoNaskhArabic',
      label: 'Noto Naskh Arabic',
      roleHint: 'UI / teaching candidate',
      licenceFile: 'assets/fonts/OFL-NotoNaskhArabic.txt',
    ),
  ];

  static const TextStyle displayStyle = TextStyle(
    fontFamily: display,
    fontSize: 36,
    fontWeight: FontWeight.w600,
    height: 1.4,
  );

  static const TextStyle uiStyle = TextStyle(
    fontFamily: ui,
    fontSize: 28,
    fontWeight: FontWeight.w500,
    height: 1.4,
  );
}

class FontCandidate {
  const FontCandidate({
    required this.family,
    required this.label,
    required this.roleHint,
    required this.licenceFile,
  });

  final String family;
  final String label;
  final String roleHint;
  final String licenceFile;
}

/// Fixed Unicode logical strings for M0.1 font QA (no presentation forms).
abstract final class FontQaStrings {
  static const String wordRasama = 'رَسَمَ';
  static const String wordMasaka = 'مَسَكَ';
  static const String wordDafaa = 'دَفَعَ';
  static const String wordWaqafa = 'وَقَفَ';
  static const String wordAkala = 'أَكَلَ';

  /// Isolated tiles separated by normal U+0020 spaces.
  static const String isolatedTiles = 'رَ سَ مَ';

  /// Joined pair س+م with fatha.
  static const String joinedSam = 'سَمَ';

  static const String sentenceHaya = 'هَيَّا نُكْمِل';

  static const List<String> all = <String>[
    wordRasama,
    wordMasaka,
    wordDafaa,
    wordWaqafa,
    wordAkala,
    isolatedTiles,
    joinedSam,
    sentenceHaya,
  ];

  static const List<double> sizesSp = <double>[32, 72, 140];
}
