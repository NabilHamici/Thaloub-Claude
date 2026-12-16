import 'package:flutter/widgets.dart';

import '../data/repositories/progress_repository.dart';

/// Provides the [ProgressRepository] to Home, the path and the adult area,
/// and rebuilds them when progress or the active child changes.
class ProgressScope extends InheritedNotifier<ProgressRepository> {
  const ProgressScope({super.key, required ProgressRepository repository, required super.child}) : super(notifier: repository);

  /// The nearest repository, or null (screens built alone in tests).
  static ProgressRepository? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<ProgressScope>()?.notifier;

  static ProgressRepository of(BuildContext context) {
    final ProgressRepository? r = maybeOf(context);
    assert(r != null, 'No ProgressScope above this widget');
    return r!;
  }
}
