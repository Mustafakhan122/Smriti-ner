import '../models/dda_profile_model.dart';
import '../models/game_session_model.dart';

/// Shared, non-diagnostic Dynamic Difficulty Adjustment service for all 4 games.
class DdaService {
  static const List<DifficultyLevel> order = [
    DifficultyLevel.BEGINNER,
    DifficultyLevel.INTERMEDIATE,
    DifficultyLevel.ADVANCED,
  ];

  /// Evaluate recent sessions for a game and adjust difficulty gradually (never abruptly).
  DdaProfileModel evaluateNextProfile({
    required String gameSlug,
    required DifficultyLevel currentDifficulty,
    required List<GameSessionModel> recentSessions,
  }) {
    if (recentSessions.length < 2) {
      return DdaProfileModel.fromBaseline(
        gameSlug,
        currentDifficulty,
        reason: 'Maintained $currentDifficulty until at least 2 recent sessions are played.',
      );
    }

    final window = recentSessions.take(3).toList();
    final avgAccuracy = window.map((s) => s.accuracy).reduce((a, b) => a + b) / window.length;
    final currentIdx = order.indexOf(currentDifficulty);
    var nextIdx = currentIdx;
    late String reason;

    if (avgAccuracy > 85.0) {
      nextIdx = (currentIdx + 1).clamp(0, order.length - 1);
      reason = nextIdx > currentIdx
          ? 'Accuracy averaged ${avgAccuracy.toStringAsFixed(0)}%; gradually increased to ${order[nextIdx].name}.'
          : 'Accuracy averaged ${avgAccuracy.toStringAsFixed(0)}%; maintained ADVANCED.';
    } else if (avgAccuracy < 50.0) {
      nextIdx = (currentIdx - 1).clamp(0, order.length - 1);
      reason = nextIdx < currentIdx
          ? 'Accuracy averaged ${avgAccuracy.toStringAsFixed(0)}%; gently lowered to ${order[nextIdx].name}.'
          : 'Accuracy averaged ${avgAccuracy.toStringAsFixed(0)}%; kept comfort BEGINNER level.';
    } else {
      reason = 'Accuracy averaged ${avgAccuracy.toStringAsFixed(0)}%; kept stable at ${order[nextIdx].name}.';
    }

    return DdaProfileModel.fromBaseline(gameSlug, order[nextIdx], reason: reason);
  }
}
