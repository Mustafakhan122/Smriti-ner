import 'package:flutter_test/flutter_test.dart';
import 'package:smriti_ner/models/dda_profile_model.dart';
import 'package:smriti_ner/models/game_session_model.dart';
import 'package:smriti_ner/services/dda_service.dart';

void main() {
  final dda = DdaService();

  GameSessionModel makeSession(double accuracy) => GameSessionModel(
        id: 's-${accuracy.toInt()}',
        patientId: 'p1',
        gameSlug: 'memory_match',
        difficulty: 'BEGINNER',
        durationSeconds: 45,
        attempts: 4,
        accuracy: accuracy,
        score: accuracy,
        startedAt: '2026-12-04T08:00:00Z',
        completedAt: '2026-12-04T08:01:00Z',
      );

  test('DDA gradually increases difficulty when recent accuracy > 85%', () {
    final next = dda.evaluateNextProfile(
      gameSlug: 'memory_match',
      currentDifficulty: DifficultyLevel.BEGINNER,
      recentSessions: [makeSession(92), makeSession(90)],
    );
    expect(next.difficulty, DifficultyLevel.INTERMEDIATE);
    expect(next.gridRows, 3);
    expect(next.gridCols, 4);
  });

  test('DDA gently decreases difficulty when recent accuracy < 50%', () {
    final next = dda.evaluateNextProfile(
      gameSlug: 'memory_match',
      currentDifficulty: DifficultyLevel.INTERMEDIATE,
      recentSessions: [makeSession(40), makeSession(45)],
    );
    expect(next.difficulty, DifficultyLevel.BEGINNER);
  });

  test('DDA keeps difficulty stable when accuracy is between 50% and 85%', () {
    final next = dda.evaluateNextProfile(
      gameSlug: 'memory_match',
      currentDifficulty: DifficultyLevel.BEGINNER,
      recentSessions: [makeSession(70), makeSession(75)],
    );
    expect(next.difficulty, DifficultyLevel.BEGINNER);
  });
}
