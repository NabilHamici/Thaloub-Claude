/// What a game reports while a child plays (PDF §11.1 p28, engine events
/// p10–13, Attempt p25). Games only call this; recording, ids, timestamps,
/// first-attempt and hint counting live in the data layer
/// (`SessionRecorder`). Without a sink nothing is recorded.
abstract class LearningEventSink {
  /// A prompt is open: the game now accepts an answer to [promptId]
  /// (`prompt_played`). [item] names what is asked (e.g. the letter).
  void prompt(String promptId, {String? item});

  /// The child answered [promptId] with [choice]; the game judged it.
  void attempt(String promptId, {required String choice, required bool correct});

  /// Help toward [promptId] was shown ([kind]: idle, corrective, simplify).
  void hint(String promptId, {String kind = 'idle'});

  /// Any other learning/analytics event, by its PDF name.
  void event(String name, [Map<String, Object?> payload = const <String, Object?>{}]);
}
