import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/progress_scope.dart';
import '../../core/localization/profile_strings.dart';
import '../../data/repositories/progress_repository.dart';
import '../../design_system/design_system.dart';
import '../../domain/attempt/learning_export.dart';
import '../../domain/attempt/learning_records.dart';
import '../../domain/mastery/mastery.dart';
import '../../domain/progress/progress_ids.dart';
import '../../domain/progress/progress_models.dart';

/// Adult strings for the per-child learning results view.
abstract final class LearningResultsStrings {
  static const String open = 'نتائج التعلّم لهذا الطفل';
  static const String title = 'نتائج التعلّم';
  static const String noChild = 'اختر طفلًا أولًا من قائمة الملفات.';
  static const String evidence = 'أدلة القراءة (المراقب)';
  static const String none = 'لا أدلة قراءة مسجّلة بعد.';
  static const String attempts = 'محاولات التدريب';
  static const String mastery = 'إتقان (من أدلة المراقب فقط)';
  static const String copy = 'نسخ التقرير (JSON)';
  static const String copied = 'نُسخ التقرير إلى الحافظة.';
  static const String score = 'الدرجة';
  static const String note = 'ملاحظة';
  static const String help = 'مساعدة';
  static const String rules =
      'للمراقب فقط. هذا عرض لما سُجّل لهذا الطفل: أدلة القراءة منفصلة عن نجاح اللعب. لا لوحة تحليلات كاملة (خارج نطاق الـ MVP).';

  static String scoreLabel(int s) => switch (s) {
        2 => 'قرأ وحده',
        1 => 'بمساعدة',
        0 => 'لم يقرأ',
        _ => '$s',
      };

  static String kindLabel(String kind) => switch (kind) {
        'baseline_cold_read' => 'قراءة باردة أساسية',
        'cold_read' => 'قراءة باردة بعد التدريب',
        'retention_48h' => 'مراجعة 48 ساعة',
        'transfer' => 'نقل',
        _ => kind,
      };
}

/// Adult review of one child's saved progress, reading evidence and a
/// clipboard JSON export. Behind the adult gate only (PDF OBS-01). Not a
/// parent dashboard (PDF p5 §2.2).
class ChildLearningResultsScreen extends StatefulWidget {
  const ChildLearningResultsScreen({super.key, this.now});

  final int Function()? now;

  @override
  State<ChildLearningResultsScreen> createState() => _ChildLearningResultsScreenState();
}

class _ChildLearningResultsScreenState extends State<ChildLearningResultsScreen> {
  ProgressRepository? _repo;
  bool _booted = false;
  ChildProfile? _child;
  ChildProgress _progress = ChildProgress.empty;
  int _pathProgress = 0;
  List<ReadingEvidence> _evidence = const <ReadingEvidence>[];
  List<AttemptRecord> _attempts = const <AttemptRecord>[];
  List<MasteryRecord> _mastery = const <MasteryRecord>[];
  String? _toast;

  int _now() => widget.now?.call() ?? DateTime.now().toUtc().millisecondsSinceEpoch;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _repo ??= ProgressScope.of(context);
    if (_booted) {
      return;
    }
    _booted = true;
    unawaited(_load());
  }

  Future<void> _load() async {
    final ProgressRepository repo = _repo!;
    final ChildProfile? child = repo.activeChild;
    if (child == null) {
      if (mounted) {
        setState(() => _child = null);
      }
      return;
    }
    final ChildProgress progress = await repo.store.progress(child.childId);
    final List<ReadingEvidence> evidence = await repo.store.readingEvidence(child.childId);
    final List<AttemptRecord> attempts = await repo.store.attempts(child.childId);
    final List<MasteryRecord> mastery = await repo.store.mastery(child.childId);
    if (!mounted) {
      return;
    }
    setState(() {
      _child = child;
      _progress = progress;
      _pathProgress = progress.prefixDone(FathaIds.steps);
      _evidence = evidence;
      _attempts = attempts;
      _mastery = mastery;
      _toast = null;
    });
  }

  Future<void> _copy() async {
    final ChildProfile? child = _child;
    if (child == null) {
      return;
    }
    final String json = LearningExport.build(
      profile: child,
      progress: _progress,
      pathProgress: _pathProgress,
      evidence: _evidence,
      attempts: _attempts,
      mastery: _mastery,
      exportedAt: _now(),
    );
    await Clipboard.setData(ClipboardData(text: json));
    if (!mounted) {
      return;
    }
    setState(() => _toast = LearningResultsStrings.copied);
  }

  @override
  Widget build(BuildContext context) {
    final ChildProfile? child = _child;
    return Scaffold(
      key: const Key('learning-results-screen'),
      backgroundColor: NabilColors.paper,
      appBar: AppBar(title: const Text(LearningResultsStrings.title)),
      body: child == null
          ? const Center(child: Text(LearningResultsStrings.noChild, key: Key('learning-results-no-child')))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                const Text(LearningResultsStrings.rules, style: TextStyle(fontSize: 14)),
                const SizedBox(height: 12),
                Text(
                  '${ProfileStrings.stars}: ${ProfileStrings.westernDigits(_progress.pathStars)} / ${ProfileStrings.westernDigits(FathaIds.steps.length)}'
                  ' · تقدّم المسار: ${ProfileStrings.westernDigits(_pathProgress)}',
                  key: const Key('learning-results-progress'),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(
                  '${LearningResultsStrings.attempts}: ${ProfileStrings.westernDigits(_attempts.length)}',
                  key: const Key('learning-results-attempt-count'),
                ),
                const SizedBox(height: 16),
                const Text(LearningResultsStrings.evidence, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                if (_evidence.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text(LearningResultsStrings.none, key: Key('learning-results-empty')),
                  )
                else
                  for (final ReadingEvidence e in _evidence)
                    Card(
                      key: Key('learning-evidence-${e.evidenceId}'),
                      child: ListTile(
                        title: Text('${LearningResultsStrings.kindLabel(e.probeKind)} · ${e.itemId}'),
                        subtitle: Text(
                          '${LearningResultsStrings.score}: ${LearningResultsStrings.scoreLabel(e.observerScore)}'
                          '${e.assistance == null || e.assistance!.isEmpty ? '' : '\n${LearningResultsStrings.help}: ${e.assistance}'}'
                          '${e.note == null || e.note!.isEmpty ? '' : '\n${LearningResultsStrings.note}: ${e.note}'}',
                        ),
                        trailing: Text('${e.observerScore}', key: Key('learning-evidence-score-${e.probeId}')),
                      ),
                    ),
                const SizedBox(height: 16),
                const Text(LearningResultsStrings.mastery, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                for (final MasteryRecord m in _mastery)
                  ListTile(
                    key: Key('learning-mastery-${m.skillId}'),
                    title: Text(m.skillId),
                    subtitle: Text(
                      m.estimatedLevel == null
                          ? 'لا درجة بعد'
                          : '${LearningResultsStrings.score}: ${LearningResultsStrings.scoreLabel(m.estimatedLevel!)} · n=${m.evidenceCount}',
                    ),
                  ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  key: const Key('learning-results-copy'),
                  onPressed: _copy,
                  icon: const Icon(Icons.copy_rounded),
                  label: const Text(LearningResultsStrings.copy),
                ),
                if (_toast != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(_toast!, key: const Key('learning-results-copied')),
                  ),
              ],
            ),
    );
  }
}
