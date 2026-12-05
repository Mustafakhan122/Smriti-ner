enum DifficultyLevel { BEGINNER, INTERMEDIATE, ADVANCED }

class DdaProfileModel {
  final String gameSlug;
  final DifficultyLevel difficulty;
  final int gridRows;
  final int gridCols;
  final int itemCount;
  final int timeLimitSec;
  final int choicesCount;
  final int distractorsCount;
  final int rounds;
  final int sequenceLength;
  final String reason;

  const DdaProfileModel({
    required this.gameSlug,
    required this.difficulty,
    required this.gridRows,
    required this.gridCols,
    required this.itemCount,
    required this.timeLimitSec,
    required this.choicesCount,
    required this.distractorsCount,
    required this.rounds,
    required this.sequenceLength,
    required this.reason,
  });

  factory DdaProfileModel.fromBaseline(String gameSlug, DifficultyLevel level, {String? reason}) {
    switch (level) {
      case DifficultyLevel.BEGINNER:
        return DdaProfileModel(
          gameSlug: gameSlug,
          difficulty: level,
          gridRows: 2,
          gridCols: 2,
          itemCount: 3,
          timeLimitSec: 60,
          choicesCount: 3,
          distractorsCount: 2,
          rounds: 4,
          sequenceLength: 3,
          reason: reason ?? 'Initialized from BEGINNER baseline profile',
        );
      case DifficultyLevel.INTERMEDIATE:
        return DdaProfileModel(
          gameSlug: gameSlug,
          difficulty: level,
          gridRows: 3,
          gridCols: 4,
          itemCount: 6,
          timeLimitSec: 45,
          choicesCount: 4,
          distractorsCount: 3,
          rounds: 5,
          sequenceLength: 4,
          reason: reason ?? 'Initialized from INTERMEDIATE baseline profile',
        );
      case DifficultyLevel.ADVANCED:
        return DdaProfileModel(
          gameSlug: gameSlug,
          difficulty: level,
          gridRows: 4,
          gridCols: 4,
          itemCount: 8,
          timeLimitSec: 30,
          choicesCount: 4,
          distractorsCount: 4,
          rounds: 6,
          sequenceLength: 5,
          reason: reason ?? 'Initialized from ADVANCED baseline profile',
        );
    }
  }
}
