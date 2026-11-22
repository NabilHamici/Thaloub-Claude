import 'package:material_ui/material_ui.dart';

import '../../core/localization/app_fonts.dart';

/// Temporary M0.1 font / harakat QA screen — **not** product UI.
///
/// One page per candidate font (swipe or Next/Prev). Optional
/// `--dart-define=FONT_QA_FOCUS=Cairo` shows a single font for capture.
class FontTestScreen extends StatefulWidget {
  const FontTestScreen({super.key, this.focusFamily});

  final String? focusFamily;

  static String? focusFromEnvironment() {
    const String raw = String.fromEnvironment('FONT_QA_FOCUS');
    if (raw.isEmpty) {
      return null;
    }
    return raw;
  }

  @override
  State<FontTestScreen> createState() => _FontTestScreenState();
}

class _FontTestScreenState extends State<FontTestScreen> {
  late final PageController _controller;
  late final List<FontCandidate> _fonts;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    final String? focus =
        widget.focusFamily ?? FontTestScreen.focusFromEnvironment();
    _fonts = focus == null
        ? AppFonts.candidates
        : AppFonts.candidates
            .where((FontCandidate c) => c.family == focus)
            .toList(growable: false);
    _controller = PageController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // FONT TEST PLACEHOLDER (M0.1) — not child-facing product UI.
    final FontCandidate current = _fonts[_index];

    return Scaffold(
      backgroundColor: const Color(0xFFF7F4EF),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 2, 10, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const Text(
                    'M0.1 FontTestScreen (temporary QA — not product Home)',
                    textDirection: TextDirection.ltr,
                    style: TextStyle(fontSize: 10, color: Color(0xFF6B6570)),
                  ),
                  Text(
                    '${current.label}  (${_index + 1}/${_fonts.length})  ·  ${current.family}',
                    key: ValueKey<String>('font-header-${current.family}'),
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2B2225),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _fonts.length,
                onPageChanged: (int i) => setState(() => _index = i),
                itemBuilder: (BuildContext context, int i) {
                  return _FontCandidatePage(candidate: _fonts[i]);
                },
              ),
            ),
            if (_fonts.length > 1)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 2, 12, 6),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: SizedBox(
                        height: 36,
                        child: OutlinedButton(
                          key: const Key('font_qa_prev'),
                          onPressed: _index == 0
                              ? null
                              : () => _controller.previousPage(
                                    duration: const Duration(milliseconds: 200),
                                    curve: Curves.easeOut,
                                  ),
                          child: const Text(
                            'Prev',
                            textDirection: TextDirection.ltr,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SizedBox(
                        height: 36,
                        child: FilledButton(
                          key: const Key('font_qa_next'),
                          onPressed: _index >= _fonts.length - 1
                              ? null
                              : () => _controller.nextPage(
                                    duration: const Duration(milliseconds: 200),
                                    curve: Curves.easeOut,
                                  ),
                          child: const Text(
                            'Next',
                            textDirection: TextDirection.ltr,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FontCandidatePage extends StatelessWidget {
  const _FontCandidatePage({required this.candidate});

  final FontCandidate candidate;

  TextStyle _style(double size) {
    // Explicit height so fatha / shadda are not clipped at large sizes.
    final double height = size >= 100 ? 1.8 : 1.6;
    return TextStyle(
      fontFamily: candidate.family,
      fontSize: size,
      fontWeight: FontWeight.w800,
      height: height,
      color: const Color(0xFF1A1517),
    );
  }

  /// Optional `--dart-define=FONT_QA_BAND=32|72|140` shows one size band
  /// so a landscape simulator screenshot fits without scrolling.
  static String bandFromEnvironment() {
    const String raw = String.fromEnvironment('FONT_QA_BAND');
    return raw;
  }

  @override
  Widget build(BuildContext context) {
    final String band = bandFromEnvironment();
    final List<Widget> bands = <Widget>[
      if (band.isEmpty || band == '32')
        _Band(
          label: '32 sp',
          child: _SamplesRow(
            style: _style(32),
            includeAllWords: true,
            includeSentence: true,
          ),
        ),
      if (band.isEmpty || band == '72')
        _Band(
          label: '72 sp',
          child: _SamplesRow(
            style: _style(72),
            includeAllWords: true,
            includeSentence: true,
          ),
        ),
      if (band.isEmpty || band == '140' || band == '140a')
        _Band(
          label: '140 sp (رَسَمَ + isolated tiles)',
          child: _LargeSamplesColumn(style: _style(140), part: 'a'),
        ),
      if (band.isEmpty || band == '140' || band == '140b')
        _Band(
          label: '140 sp (سَمَ joined pair)',
          child: _LargeSamplesColumn(style: _style(140), part: 'b'),
        ),
      if (band.isEmpty || band == '140' || band == '140c')
        _Band(
          label: '140 sp (هَيَّا نُكْمِل)',
          child: _LargeSamplesColumn(style: _style(140), part: 'c'),
        ),
    ];

    // LTR chrome; Arabic samples keep RTL shaping via Unicode.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(8, 2, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (int i = 0; i < bands.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(height: 6),
              bands[i],
            ],
          ],
        ),
      ),
    );
  }
}

class _Band extends StatelessWidget {
  const _Band({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFFFFFCF8),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE6DFD4)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 2, 6, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              label,
              style: const TextStyle(fontSize: 10, color: Color(0xFF6B6570)),
            ),
            child,
          ],
        ),
      ),
    );
  }
}

class _SamplesRow extends StatelessWidget {
  const _SamplesRow({
    required this.style,
    required this.includeAllWords,
    required this.includeSentence,
  });

  final TextStyle style;
  final bool includeAllWords;
  final bool includeSentence;

  @override
  Widget build(BuildContext context) {
    final List<String> words = includeAllWords
        ? <String>[
            FontQaStrings.wordRasama,
            FontQaStrings.wordMasaka,
            FontQaStrings.wordDafaa,
            FontQaStrings.wordWaqafa,
            FontQaStrings.wordAkala,
          ]
        : <String>[FontQaStrings.wordRasama];

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 14,
      runSpacing: 2,
      children: <Widget>[
        for (final String word in words)
          Text(word, textDirection: TextDirection.rtl, style: style),
        _IsolatedTiles(style: style),
        Text(
          FontQaStrings.joinedSam,
          textDirection: TextDirection.rtl,
          style: style,
        ),
        if (includeSentence)
          Text(
            FontQaStrings.sentenceHaya,
            textDirection: TextDirection.rtl,
            style: style,
          ),
      ],
    );
  }
}

/// 140 sp samples split across bands (`a` / `b`) so each fits one landscape view.
class _LargeSamplesColumn extends StatelessWidget {
  const _LargeSamplesColumn({required this.style, required this.part});

  final TextStyle style;
  final String part;

  @override
  Widget build(BuildContext context) {
    if (part == 'b') {
      return Text(
        FontQaStrings.joinedSam,
        textAlign: TextAlign.center,
        textDirection: TextDirection.rtl,
        style: style,
      );
    }
    if (part == 'c') {
      return Text(
        FontQaStrings.sentenceHaya,
        textAlign: TextAlign.center,
        textDirection: TextDirection.rtl,
        style: style,
      );
    }
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 20,
      children: <Widget>[
        Text(
          FontQaStrings.wordRasama,
          textDirection: TextDirection.rtl,
          style: style,
        ),
        _IsolatedTiles(style: style),
      ],
    );
  }
}

/// Isolated teaching letters as separate tiles (never one continuous string).
class _IsolatedTiles extends StatelessWidget {
  const _IsolatedTiles({required this.style});

  final TextStyle style;

  static const List<String> _tiles = <String>['رَ', 'سَ', 'مَ'];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 6,
      children: <Widget>[
        for (final String tile in _tiles)
          DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xFFFFFFFF),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFD9D0C4)),
            ),
            child: Padding(
              // Extra top padding so fatha is not clipped by the tile border.
              padding: const EdgeInsets.fromLTRB(8, 12, 8, 6),
              child: Text(
                tile,
                textDirection: TextDirection.rtl,
                style: style,
              ),
            ),
          ),
      ],
    );
  }
}
