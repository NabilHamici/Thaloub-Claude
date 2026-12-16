import 'thaloob_springs.dart';

/// A step in a performance: set a pose and hold it for [duration] seconds.
class PerfStep {
  const PerfStep(this.pose, this.duration, {this.onEnter});

  /// Named pose to set on ThaloobScene.
  final String pose;

  /// How long to hold this step before advancing.
  final double duration;

  /// Optional callback when this step starts (for kicks, FX, etc.)
  final void Function(ThaloobSpringSystem springs)? onEnter;
}

/// A complete character performance: a sequence of timed pose changes
/// that the spring system blends between naturally.
///
/// Performances are run by [ThaloobPerformanceRunner] and can be cancelled
/// at any time by starting a new performance.
class ThaloobPerformance {
  ThaloobPerformance({
    required this.name,
    required this.steps,
    this.loop = false,
  });

  final String name;
  final List<PerfStep> steps;
  final bool loop;
}

/// Callback for the clip game to react to performance events.
typedef PerfCallback = void Function(String event, String pose);

/// Runs performances on a ThaloobFlameComponent, advancing through
/// steps over time and setting poses that the spring system blends to.
class ThaloobPerformanceRunner {
  ThaloobPerformance? _current;
  int _stepIndex = 0;
  double _stepTimer = 0;
  PerfCallback? onEvent;

  String? get currentName => _current?.name;
  bool get isRunning => _current != null;

  ThaloobSpringSystem? _springs;

  /// Start a new performance, cancelling any current one.
  void start(ThaloobPerformance perf, ThaloobSpringSystem springs) {
    _current = perf;
    _springs = springs;
    _stepIndex = 0;
    _stepTimer = 0;
    if (perf.steps.isNotEmpty) {
      perf.steps[0].onEnter?.call(springs);
      onEvent?.call('step', perf.steps[0].pose);
    }
  }

  /// Stop the current performance.
  void stop() {
    _current = null;
  }

  /// Advance the performance by [dt] seconds.
  /// Returns the current pose name, or null if no performance is running.
  String? advance(double dt) {
    final ThaloobPerformance? perf = _current;
    if (perf == null || perf.steps.isEmpty) return null;

    _stepTimer += dt;
    final PerfStep step = perf.steps[_stepIndex];

    if (_stepTimer >= step.duration) {
      _stepTimer -= step.duration;
      _stepIndex++;

      if (_stepIndex >= perf.steps.length) {
        if (perf.loop) {
          _stepIndex = 0;
        } else {
          final String lastName = step.pose;
          _current = null;
          onEvent?.call('finished', lastName);
          return null;
        }
      }

      final PerfStep next = perf.steps[_stepIndex];
      next.onEnter?.call(_springs!);
      onEvent?.call('step', next.pose);
    }

    return perf.steps[_stepIndex].pose;
  }
}

// ============================================================
// Pre-built performances for the intro scenes
// ============================================================

/// Scene 1: Thaloob enters, stumbles, recovers, greets.
ThaloobPerformance introEntrance() => ThaloobPerformance(
      name: 'introEntrance',
      steps: <PerfStep>[
        // Skip in (side view, handled by clip game position)
        const PerfStep('skipRun', 1.8),
        // Brief stumble near center
        PerfStep('stumble', 0.5, onEnter: (s) {
          s.kickSquash(-0.35);
          s.kickEars(420);
          s.kickTail(-150);
        }),
        // Recovery — turn to front, surprised then happy
        PerfStep('surprised', 0.3, onEnter: (s) {
          s.kickBody(80);
          s.kickSquash(-0.7);
        }),
        // Hello wave
        const PerfStep('hello', 1.8),
      ],
    );

/// Scene 1: Present the letter (after entrance, while voice plays).
ThaloobPerformance introPresentLetter() => ThaloobPerformance(
      name: 'presentLetter',
      steps: <PerfStep>[
        const PerfStep('talking', 1.0),
        const PerfStep('point', 0.8),
        const PerfStep('talking', 0.8),
        const PerfStep('proud', 1.2),
      ],
      loop: true,
    );

/// Scene 1-2: Listening mood (looping hold between actions).
ThaloobPerformance listeningMood() => ThaloobPerformance(
      name: 'listening',
      steps: <PerfStep>[
        const PerfStep('listening', 2.0),
        PerfStep('listening', 0.3, onEnter: (s) {
          // Encouraging nod
          s.kickHead(38);
        }),
        const PerfStep('listening', 1.5),
      ],
      loop: true,
    );

/// Scene 2: Talking during "says Ra" explanation.
ThaloobPerformance talkingMood() => ThaloobPerformance(
      name: 'talking',
      steps: <PerfStep>[
        const PerfStep('talking', 1.5),
        const PerfStep('talking', 1.2),
      ],
      loop: true,
    );

/// Scene 2: Quick affirmative nod after each pronunciation.
ThaloobPerformance affirmativeNod() => ThaloobPerformance(
      name: 'nod',
      steps: <PerfStep>[
        PerfStep('excited', 0.3, onEnter: (s) {
          s.kickHead(-40);
          s.kickSquash(0.3);
        }),
        const PerfStep('nod', 0.4),
        const PerfStep('proud', 0.5),
      ],
    );

/// Scene 2: Curious mood between pronunciations.
ThaloobPerformance curiousMood() => ThaloobPerformance(
      name: 'curious',
      steps: <PerfStep>[
        const PerfStep('curious', 2.0),
        const PerfStep('curious', 1.5),
      ],
      loop: true,
    );

/// Scene 3: Anticipation before word reveal.
ThaloobPerformance anticipation() => ThaloobPerformance(
      name: 'anticipation',
      steps: <PerfStep>[
        const PerfStep('curious', 0.8),
        const PerfStep('listening', 0.6),
      ],
      loop: true,
    );

/// Scene 3: Surprise + aha discovery when word appears.
ThaloobPerformance discoveryReaction() => ThaloobPerformance(
      name: 'discovery',
      steps: <PerfStep>[
        PerfStep('surprised', 0.35, onEnter: (s) {
          s.kickBody(-60);
          s.kickEars(-120);
          s.kickSquash(-0.5);
        }),
        PerfStep('excited', 0.5, onEnter: (s) {
          s.kickHead(-40);
          s.kickSquash(0.3);
        }),
        const PerfStep('point', 0.8),
        const PerfStep('proud', 1.0),
      ],
    );

/// Scene 3: Proud hold after discovery.
ThaloobPerformance proudMood() => ThaloobPerformance(
      name: 'proud',
      steps: <PerfStep>[
        const PerfStep('proud', 2.0),
        const PerfStep('proud', 1.5),
      ],
      loop: true,
    );

/// Scene 4: Encouraging the child during "it's your turn".
ThaloobPerformance encouragement() => ThaloobPerformance(
      name: 'encourage',
      steps: <PerfStep>[
        const PerfStep('talking', 0.8),
        const PerfStep('listening', 1.0),
      ],
      loop: true,
    );

/// Scene 4: Clapping/encouraging during the child's letter pulse.
ThaloobPerformance encourageClap() => ThaloobPerformance(
      name: 'clap',
      steps: <PerfStep>[
        PerfStep('excited', 0.3, onEnter: (s) {
          s.kickBody(45);
          s.kickSquash(-0.7);
        }),
        const PerfStep('nod', 0.3),
        const PerfStep('excited', 0.4),
      ],
    );

/// Scene 4: Full celebration with hop.
ThaloobPerformance celebration() => ThaloobPerformance(
      name: 'celebrate',
      steps: <PerfStep>[
        // Wind-up
        PerfStep('hopLand', 0.28, onEnter: (s) {
          s.kickSquash(-0.8);
          s.kickBody(100);
          s.kickEars(300);
        }),
        // Launch
        PerfStep('hopUp', 0.12, onEnter: (s) {
          s.kickSquash(0.5);
        }),
        // Celebrate at apex
        const PerfStep('celebrate', 1.5),
        // Joy hold
        const PerfStep('excited', 1.0),
      ],
    );

/// Scene 4: Goodbye wave.
ThaloobPerformance goodbyeWave() => ThaloobPerformance(
      name: 'goodbye',
      steps: <PerfStep>[
        const PerfStep('hello', 1.5),
        const PerfStep('proud', 0.8),
      ],
    );
