import 'package:flutter_test/flutter_test.dart';
import 'package:osratouna_fatha/engines/common/exit_guard.dart';

/// PDF p5: the in-game exit is simple but not pressed by accident.
void main() {
  test('one tap arms; a second within 2 s leaves; a late second tap only re-arms', () {
    DateTime now = DateTime(2026);
    final ExitGuard g = ExitGuard(clock: () => now);
    expect(g.armed, 0);
    expect(g.tap(), isFalse, reason: 'a single tap never leaves');
    expect(g.armed, 1);
    now = now.add(const Duration(milliseconds: 900));
    expect(g.armed, closeTo(.55, .01));
    expect(g.tap(), isTrue);
    expect(g.armed, 0);
    expect(g.tap(), isFalse);
    now = now.add(const Duration(seconds: 3));
    expect(g.armed, 0, reason: 'the arming wears off');
    expect(g.tap(), isFalse, reason: 'too late: arms again instead');
    now = now.add(const Duration(milliseconds: 500));
    expect(g.tap(), isTrue);
  });
}
