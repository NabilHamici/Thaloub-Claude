import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/localization/profile_strings.dart';
import '../../design_system/design_system.dart';

/// A simple adult check (PDF OBS-01: not opened by an ordinary child tap):
/// a two-digit sum with three answers. Opened from a long press; returns
/// true only when the right answer is chosen.
abstract final class AdultGate {
  /// Tests: the next question's two numbers.
  @visibleForTesting
  static (int, int)? debugNextQuestion;

  /// The answer to the question being shown (tests).
  @visibleForTesting
  static int? debugCurrentAnswer;

  static Future<bool> show(BuildContext context, {math.Random? random}) async {
    final math.Random rng = random ?? math.Random();
    final (int a, int b) = debugNextQuestion ?? (12 + rng.nextInt(28), 11 + rng.nextInt(28));
    debugNextQuestion = null;
    final int answer = a + b;
    debugCurrentAnswer = answer;
    final Set<int> options = <int>{answer};
    while (options.length < 3) {
      final int d = (rng.nextInt(9) + 1) * (rng.nextBool() ? 1 : -1);
      options.add(answer + d);
    }
    final List<int> shuffled = options.toList()..shuffle(rng);
    final bool? ok = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext ctx) => AlertDialog(
        key: const Key('adult-gate'),
        title: const Text(ProfileStrings.adultsOnly, textAlign: TextAlign.center),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Text(ProfileStrings.gateQuestion),
            const SizedBox(height: 10),
            Text(
              '${ProfileStrings.westernDigits(a)} + ${ProfileStrings.westernDigits(b)} = ؟',
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: NabilColors.ink),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 12,
              children: <Widget>[
                for (final int v in shuffled)
                  FilledButton(
                    key: Key('adult-gate-option-$v'),
                    onPressed: () => Navigator.of(ctx).pop(v == answer),
                    child: Text(ProfileStrings.westernDigits(v), style: const TextStyle(fontSize: 22)),
                  ),
              ],
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text(ProfileStrings.cancel)),
        ],
      ),
    );
    return ok ?? false;
  }
}
