import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/progress_scope.dart';
import '../../data/repositories/progress_repository.dart';
import '../../design_system/design_system.dart';
import '../../domain/attempt/cold_read_probe.dart';
import '../../domain/attempt/learning_records.dart';

/// Adult strings. The child never sees this screen (PDF OBS-01).
abstract final class ObserverStrings {
  static const String open = 'قراءة باردة قبل الخطوة 1';
  static const String title = 'قراءة باردة';
  static const String forAdult = 'للمراقب فقط. منفصلة عن مسار اللعب.';
  static const String rules = 'لا يُشغَّل صوت، ولا تُعرض صورة للمعنى، ولا تُقال الإجابة.';
  static const String blocked = 'لا تُسجَّل قراءة أساسية بعد أن يفتح الطفل مسار المغامرة.';
  static const String saved = 'سُجّلت القراءة لهذا الطفل.';
  static const String already = 'سُجّلت من قبل. لا تُكرَّر.';
  static const String score2 = 'قرأ وحده';
  static const String score1 = 'بمساعدة';
  static const String score0 = 'لم يقرأ';
  static const String helpHint = 'ما المساعدة التي قُدّمت؟';
  static const String noteHint = 'ملاحظة للمراقب (اختياري)';
  static const String save = 'حفظ الدليل';
}

/// Baseline cold read of the PDF word [ColdReadProbe.itemId], before step 1.
///
/// No audio, no meaning picture, no hint, no training attempt.
class ColdReadScreen extends StatefulWidget {
  const ColdReadScreen({super.key});

  @override
  State<ColdReadScreen> createState() => _ColdReadScreenState();
}

class _ColdReadScreenState extends State<ColdReadScreen> {
  ProgressRepository? _repo;
  bool _booted = false;
  bool _blocked = false;
  bool _saved = false;
  String? _sessionId;
  ReadingEvidence? _existing;
  int? _score;
  late int _openedAt;
  final TextEditingController _help = TextEditingController();
  final TextEditingController _note = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _repo ??= ProgressScope.of(context);
    if (_booted) {
      return;
    }
    _booted = true;
    _openedAt = DateTime.now().toUtc().millisecondsSinceEpoch;
    unawaited(_boot());
  }

  Future<void> _boot() async {
    final ProgressRepository repo = _repo!;
    final String? childId = repo.activeChild?.childId;
    if (childId == null) {
      if (mounted) {
        setState(() => _blocked = true);
      }
      return;
    }
    final List<ReadingEvidence> prior = await repo.store.readingEvidence(childId);
    final ReadingEvidence? found = prior.where((ReadingEvidence e) => e.probeId == ColdReadProbe.id && e.itemId == ColdReadProbe.itemId && e.probeRound == ColdReadProbe.round).firstOrNull;
    if (found != null) {
      if (mounted) {
        setState(() => _existing = found);
      }
      return;
    }
    // A baseline is only cold before the child first sees the path, which
    // shows «رَسَمَ» (D-VOCAB-05), and never after step 1.
    if (repo.pathProgress > 0 || await repo.pathSeen()) {
      if (mounted) {
        setState(() => _blocked = true);
      }
      return;
    }
    final String? sid = await repo.beginColdRead();
    if (!mounted) {
      await repo.abandonStep(sid);
      return;
    }
    setState(() => _sessionId = sid);
  }

  Future<void> _save() async {
    final ProgressRepository? repo = _repo;
    final String? sid = _sessionId;
    final int? score = _score;
    if (repo == null || sid == null || score == null || _saved) {
      return;
    }
    final int duration = DateTime.now().toUtc().millisecondsSinceEpoch - _openedAt;
    final bool ok = await repo.finishColdRead(
      sessionId: sid,
      observerScore: score,
      durationMs: duration,
      assistance: _help.text,
      note: _note.text,
    );
    if (!mounted) {
      return;
    }
    setState(() => _saved = ok);
  }

  @override
  void dispose() {
    if (!_saved && _existing == null && _sessionId != null) {
      unawaited(_repo?.abandonStep(_sessionId));
    }
    _help.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: const Key('cold-read-screen'),
      backgroundColor: NabilColors.paper,
      appBar: AppBar(title: const Text(ObserverStrings.title)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: <Widget>[
            const Text(ObserverStrings.forAdult, style: TextStyle(fontSize: 18, color: NabilColors.ink)),
            const SizedBox(height: 8),
            const Text(ObserverStrings.rules, style: TextStyle(fontSize: 16, color: NabilColors.ink)),
            const SizedBox(height: 24),
            if (_blocked) const Text(ObserverStrings.blocked, key: Key('cold-read-blocked'), style: TextStyle(fontSize: 18)),
            if (_existing != null || _saved) _done(_existing?.observerScore ?? _score),
            if (_sessionId != null && !_saved && _existing == null) ...<Widget>[
              const Center(
                child: Text(
                  ColdReadProbe.itemId,
                  key: Key('cold-read-word'),
                  textDirection: TextDirection.rtl,
                  style: TextStyle(fontFamily: 'Cairo', fontSize: 72, fontWeight: FontWeight.w700, color: NabilColors.ink),
                ),
              ),
              const SizedBox(height: 24),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  _scoreButton(2, ObserverStrings.score2),
                  _scoreButton(1, ObserverStrings.score1),
                  _scoreButton(0, ObserverStrings.score0),
                ],
              ),
              if (_score == 1) ...<Widget>[
                const SizedBox(height: 16),
                TextField(
                  key: const Key('cold-read-help'),
                  controller: _help,
                  style: const TextStyle(fontSize: 18),
                  decoration: const InputDecoration(hintText: ObserverStrings.helpHint),
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                key: const Key('cold-read-note'),
                controller: _note,
                style: const TextStyle(fontSize: 18),
                decoration: const InputDecoration(hintText: ObserverStrings.noteHint),
              ),
              const SizedBox(height: 20),
              FilledButton(
                key: const Key('cold-read-save'),
                onPressed: _score == null ? null : _save,
                child: const Text(ObserverStrings.save, style: TextStyle(fontSize: 18)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _done(int? score) {
    return Column(
      key: const Key('cold-read-recorded'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(_existing != null ? ObserverStrings.already : ObserverStrings.saved, style: const TextStyle(fontSize: 18)),
        if (score != null) Text('${score}', key: const Key('cold-read-recorded-score'), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700)),
      ],
    );
  }

  Widget _scoreButton(int score, String label) {
    final bool on = _score == score;
    return FilledButton(
      key: Key('cold-read-score-$score'),
      style: FilledButton.styleFrom(backgroundColor: on ? NabilColors.ink : null),
      onPressed: () => setState(() => _score = score),
      child: Text(label, style: const TextStyle(fontSize: 18)),
    );
  }
}
