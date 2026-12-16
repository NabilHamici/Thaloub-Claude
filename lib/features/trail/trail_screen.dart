import 'package:flame/game.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/analytics/learning_events.dart';
import '../../domain/progress/game_checkpoint.dart';
import '../../engines/trail/trail_game.dart';
import '../observer/cold_read_screen.dart' show ObserverStrings;
import '../profiles/adult_gate.dart';

/// Path step 9 — «مَسارُ الصَّوتِ وَالقِراءَة» (intro + five rounds + finale).
/// Pops `true` when it finishes, `false` from the home button.
class TrailScreen extends StatefulWidget {
  const TrailScreen({super.key, this.reduceMotion = false, this.resume, this.onCheckpoint, this.events, this.onIndependentScore});

  final bool reduceMotion;

  /// Saved position to continue from (SAVE-01).
  final GameCheckpoint? resume;

  /// Where the game's checkpoints go (the path saves them for the child).
  final CheckpointSink? onCheckpoint;

  /// Where the game reports attempts and learning events (Stage 3).
  final LearningEventSink? events;

  /// Saves an adult's 0/1/2 score of the independent reading (PDF p14,
  /// p28). Returns false when it was already recorded. Null: no scoring.
  final Future<bool> Function(int score, int durationMs, String? assistance)? onIndependentScore;

  @override
  State<TrailScreen> createState() => _TrailScreenState();
}

class _TrailScreenState extends State<TrailScreen> {
  late final TrailGame _game = TrailGame(
    reduceMotion: widget.reduceMotion,
    resume: widget.resume,
    onCheckpoint: widget.onCheckpoint,
    events: widget.events,
    onComplete: () => _leave(true),
    onHome: () => _leave(false),
  );
  bool _left = false;

  void _leave(bool completed) {
    _game.cancelForExit();
    if (_left || !mounted) {
      return;
    }
    _left = true;
    Navigator.of(context).maybePop(completed);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _game.loaded;
      if (mounted) {
        _game.start();
      }
    });
  }

  @override
  void dispose() {
    _game.cancelForExit();
    super.dispose();
  }

  /// The adult's way in (OBS-01): a long press on the top-right corner,
  /// then the adult sum. Only during the independent reading; otherwise it
  /// does nothing. The game holds while the adult scores.
  Future<void> _observe() async {
    if (widget.onIndependentScore == null || _game.phase != TrailPhase.readAlone) {
      return;
    }
    _game.observerHold = true;
    try {
      if (!await AdultGate.show(context) || !mounted) {
        return;
      }
      final int ms = (_game.readAloneT * 1000).round();
      final (int, String?)? score = await showModalBottomSheet<(int, String?)>(
        context: context,
        builder: (BuildContext c) => const _ScoreSheet(),
      );
      if (score != null) {
        final bool saved = await widget.onIndependentScore!(score.$1, ms, score.$2);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(saved ? ObserverStrings.saved : ObserverStrings.already)));
        }
      }
    } finally {
      _game.observerHold = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    _game.syncSafeInsets(context);
    return Scaffold(
      backgroundColor: const Color(0xFFB9A4D8),
      body: Stack(
        children: <Widget>[
          SizedBox.expand(child: GameWidget<TrailGame>(game: _game)),
          Positioned(
            top: 0,
            right: 0,
            child: GestureDetector(
              key: const Key('trail-observer-hold'),
              behavior: HitTestBehavior.translucent,
              onLongPress: _observe,
              child: const SizedBox(width: 72, height: 72),
            ),
          ),
        ],
      ),
    );
  }
}

/// Adult-only: 2 = independent, 1 = assisted (with what help), 0 = no read
/// (PDF p28 §11.2). No answer, audio or picture is shown here.
class _ScoreSheet extends StatefulWidget {
  const _ScoreSheet();

  @override
  State<_ScoreSheet> createState() => _ScoreSheetState();
}

class _ScoreSheetState extends State<_ScoreSheet> {
  int? _score;
  final TextEditingController _help = TextEditingController();

  @override
  void dispose() {
    _help.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Text(ObserverStrings.title, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            children: <Widget>[
              for (final (int, String) o in const <(int, String)>[(2, ObserverStrings.score2), (1, ObserverStrings.score1), (0, ObserverStrings.score0)])
                ChoiceChip(
                  key: Key('trail-score-${o.$1}'),
                  label: Text(o.$2, style: const TextStyle(fontSize: 18)),
                  selected: _score == o.$1,
                  onSelected: (_) => setState(() => _score = o.$1),
                ),
            ],
          ),
          if (_score == 1) TextField(controller: _help, decoration: const InputDecoration(hintText: ObserverStrings.helpHint)),
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('trail-score-save'),
            onPressed: _score == null ? null : () => Navigator.of(context).pop((_score!, _help.text)),
            child: const Text(ObserverStrings.save, style: TextStyle(fontSize: 18)),
          ),
        ],
      ),
    );
  }
}
