import '../data/content_pack/content_pack.dart';

/// Opens one activity on one of the four PDF engines (p23).
///
/// The nine-step screens stay the journey. Each engine asks the registry
/// for its activity instead of hard-coding the letters, targets or word.
abstract final class EngineRegistry {
  static ContentActivity open(ContentPack pack, String activityId, {required String engineId}) {
    final ContentActivity activity = pack.require(activityId);
    if (activity.engineId != engineId) {
      throw ContentPackException('$activityId belongs to ${activity.engineId}, not $engineId');
    }
    return activity;
  }
}
