import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/core/localization/app_fonts.dart';

void main() {
  group('FontQaStrings Unicode hygiene', () {
    const int fatha = 0x064E;
    const int shadda = 0x0651;
    const int space = 0x0020;
    const Set<int> forbiddenSingles = <int>{
      0x200B, // ZERO WIDTH SPACE
      0x200C, // ZWNJ
      0x200D, // ZWJ
    };

    bool isPresentationForm(int code) {
      return (code >= 0xFB50 && code <= 0xFDFF) ||
          (code >= 0xFE70 && code <= 0xFEFF);
    }

    test('every sample uses expected marks/spaces and no ZW*/presentation forms',
        () {
      for (final String sample in FontQaStrings.all) {
        final List<int> codes = sample.runes.toList(growable: false);

        expect(
          codes.any(forbiddenSingles.contains),
          isFalse,
          reason: 'forbidden ZW* in $sample',
        );
        expect(
          codes.any(isPresentationForm),
          isFalse,
          reason: 'presentation form in $sample',
        );
      }

      expect(FontQaStrings.sentenceHaya.runes, contains(fatha));
      expect(FontQaStrings.sentenceHaya.runes, contains(shadda));
      expect(FontQaStrings.sentenceHaya.runes, contains(space));
      expect(FontQaStrings.isolatedTiles.runes, contains(space));
      expect(FontQaStrings.isolatedTiles.runes.where((int c) => c == space).length, 2);

      for (final String word in <String>[
        FontQaStrings.wordRasama,
        FontQaStrings.wordMasaka,
        FontQaStrings.wordDafaa,
        FontQaStrings.wordWaqafa,
        FontQaStrings.wordAkala,
        FontQaStrings.joinedSam,
      ]) {
        expect(word.runes, contains(fatha), reason: word);
        expect(word.contains(' '), isFalse, reason: word);
      }
    });
  });
}
