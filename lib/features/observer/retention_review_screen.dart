import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/progress_scope.dart';
import '../../data/repositories/progress_repository.dart';
import '../../design_system/design_system.dart';
import '../../domain/mastery/mastery.dart';
import 'cold_read_screen.dart' show ObserverStrings;

/// Adult strings for the 48-hour review. The child never navigates here
/// (it is behind the adult gate, PDF OBS-01).
abstract final class RetentionStrings {
  static const String open = 'مراجعة بعد 48 ساعة';
  static const String title = 'مراجعة الاحتفاظ (48 ساعة)';
  static const String rules = 'للمراقب فقط. يُعرض الحرف وحده: لا صوت، ولا صورة، ولا تلميح. قيّم قراءة الطفل للصوت.';
  static const String notScheduled = 'لم تُجدوَل بعد: تبدأ بعد أن يُكمل الطفل الخطوة 9.';
  static const String pending = 'مُجدوَلة. موعدها:';
  static const String overdue = 'متأخرة عن موعدها؛ يمكن إجراؤها الآن وسيُسجَّل التأخير.';
  static const String completed = 'اكتملت المراجعة لهذا الطفل.';
  static const String transfer = 'كلمة النقل المخصّصة: بانتظار بنك كلمات يعتمده المختص. لا تُعرض أي كلمة غير معتمدة.';
}

/// The 48-hour review (PDF p3: "after two days a sample of sounds and a new
/// reserved word"). The sound sample is the three taught letters, scored
/// 0/1/2 by the adult (p28 §11.2). The reserved-word part stays off until a
/// specialist-approved bank is in the content pack.
class RetentionReviewScreen extends StatefulWidget {
  const RetentionReviewScreen({super.key, this.now});

  /// Test clock (epoch ms); the real clock when null.
  final int Function()? now;

  @override
  State<RetentionReviewScreen> createState() => _RetentionReviewScreenState();
}

class _RetentionReviewScreenState extends State<RetentionReviewScreen> {
  ProgressRepository? _repo;
  bool _booted = false;
  RetentionStatus? _status;
  String? _sessionId;
  bool _scoredAny = false;
  int? _score;
  late int _shownAt;
  final TextEditingController _help = TextEditingController();

  int _now() => widget.now?.call() ?? DateTime.now().toUtc().millisecondsSinceEpoch;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _repo ??= ProgressScope.of(context);
    if (_booted) {
      return;
    }
    _booted = true;
    unawaited(_boot());
  }

  Future<void> _boot() async {
    final RetentionStatus? st = await _repo!.retentionStatus(now: _now());
    String? sid;
    if (st != null && st.canAdminister) {
      sid = await _repo!.beginRetentionReview(now: _now());
    }
    if (!mounted) {
      await _repo!.abandonStep(sid);
      return;
    }
    setState(() {
      _status = st;
      _sessionId = sid;
      _shownAt = _now();
    });
  }

  @override
  void dispose() {
    // Left part-way: scored items stay; the session is closed as abandoned.
    final RetentionStatus? st = _status;
    if (_sessionId != null && st != null && st.state != RetentionState.completed) {
      unawaited(_repo!.abandonStep(_sessionId));
    }
    _help.dispose();
    super.dispose();
  }

  Future<void> _save(String item) async {
    final int? score = _score;
    if (score == null || _sessionId == null) {
      return;
    }
    await _repo!.scoreRetentionItem(sessionId: _sessionId!, itemId: item, observerScore: score, durationMs: _now() - _shownAt, assistance: _help.text, now: _now());
    final RetentionStatus? st = await _repo!.retentionStatus(now: _now());
    if (!mounted) {
      return;
    }
    setState(() {
      _status = st;
      _scoredAny = true;
      _score = null;
      _help.clear();
      _shownAt = _now();
    });
  }

  @override
  Widget build(BuildContext context) {
    final RetentionStatus? st = _status;
    return Scaffold(
      backgroundColor: NabilColors.paper,
      appBar: AppBar(title: const Text(RetentionStrings.title)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          const Text(RetentionStrings.rules, style: TextStyle(fontSize: 16, color: NabilColors.ink)),
          const SizedBox(height: 16),
          if (st != null) ..._body(st),
          const SizedBox(height: 24),
          const Text(RetentionStrings.transfer, key: Key('retention-transfer-unavailable'), style: TextStyle(fontSize: 15, color: NabilColors.ink)),
        ],
      ),
    );
  }

  List<Widget> _body(RetentionStatus st) {
    switch (st.state) {
      case RetentionState.notScheduled:
        return <Widget>[const Text(RetentionStrings.notScheduled, key: Key('retention-not-scheduled'), style: TextStyle(fontSize: 18))];
      case RetentionState.pending:
        final DateTime due = DateTime.fromMillisecondsSinceEpoch(st.dueAt!).toLocal();
        return <Widget>[
          Text('${RetentionStrings.pending} ${due.year}-${_two(due.month)}-${_two(due.day)} ${_two(due.hour)}:${_two(due.minute)}', key: const Key('retention-pending'), style: const TextStyle(fontSize: 18)),
        ];
      case RetentionState.completed:
        return <Widget>[
          Text(_scoredAny ? ObserverStrings.saved : RetentionStrings.completed, key: const Key('retention-completed'), style: const TextStyle(fontSize: 18)),
        ];
      case RetentionState.due:
      case RetentionState.overdue:
        final String item = st.remaining.first;
        return <Widget>[
          if (st.state == RetentionState.overdue) const Text(RetentionStrings.overdue, key: Key('retention-overdue'), style: TextStyle(fontSize: 16)),
          Center(
            child: Text(item, key: const Key('retention-item'), textDirection: TextDirection.rtl, style: const TextStyle(fontFamily: 'Cairo', fontSize: 120, fontWeight: FontWeight.w800, color: NabilColors.ink)),
          ),
          Text('${st.scored.length + 1} / ${st.scored.length + st.remaining.length}', textAlign: TextAlign.center),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            children: <Widget>[
              _scoreButton(2, ObserverStrings.score2),
              _scoreButton(1, ObserverStrings.score1),
              _scoreButton(0, ObserverStrings.score0),
            ],
          ),
          if (_score == 1)
            TextField(controller: _help, decoration: const InputDecoration(hintText: ObserverStrings.helpHint)),
          const SizedBox(height: 12),
          Align(
            child: FilledButton(
              key: const Key('retention-save'),
              onPressed: _score == null ? null : () => _save(item),
              child: const Text(ObserverStrings.save, style: TextStyle(fontSize: 18)),
            ),
          ),
        ];
    }
  }

  Widget _scoreButton(int score, String label) {
    final bool on = _score == score;
    return ChoiceChip(
      key: Key('retention-score-$score'),
      label: Text(label, style: const TextStyle(fontSize: 18)),
      selected: on,
      onSelected: (_) => setState(() => _score = score),
    );
  }

  static String _two(int v) => v.toString().padLeft(2, '0');
}
