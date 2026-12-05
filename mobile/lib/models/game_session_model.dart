class GameSessionModel {
  final String id;
  final String patientId;
  final String gameSlug;
  final String difficulty;
  final int durationSeconds;
  final int attempts;
  final double accuracy;
  final double score;
  final double maxScore;
  final String completionStatus;
  final String languageCode;
  final String startedAt;
  final String completedAt;
  final bool synced;

  const GameSessionModel({
    required this.id,
    required this.patientId,
    required this.gameSlug,
    required this.difficulty,
    required this.durationSeconds,
    required this.attempts,
    required this.accuracy,
    required this.score,
    this.maxScore = 100.0,
    this.completionStatus = 'completed',
    this.languageCode = 'en',
    required this.startedAt,
    required this.completedAt,
    this.synced = false,
  });

  Map<String, dynamic> toDbMap() => {
        'id': id,
        'patient_id': patientId,
        'game_slug': gameSlug,
        'difficulty': difficulty,
        'duration_seconds': durationSeconds,
        'attempts': attempts,
        'accuracy': accuracy,
        'score': score,
        'max_score': maxScore,
        'completion_status': completionStatus,
        'language_code': languageCode,
        'started_at': startedAt,
        'completed_at': completedAt,
        'created_at': startedAt,
        'updated_at': completedAt,
        'synced': synced ? 1 : 0,
      };

  factory GameSessionModel.fromDbMap(Map<String, dynamic> map) => GameSessionModel(
        id: map['id'] as String,
        patientId: map['patient_id'] as String,
        gameSlug: map['game_slug'] as String,
        difficulty: map['difficulty'] as String,
        durationSeconds: (map['duration_seconds'] as num).toInt(),
        attempts: (map['attempts'] as num).toInt(),
        accuracy: (map['accuracy'] as num).toDouble(),
        score: (map['score'] as num).toDouble(),
        maxScore: (map['max_score'] as num?)?.toDouble() ?? 100.0,
        completionStatus: (map['completion_status'] as String?) ?? 'completed',
        languageCode: (map['language_code'] as String?) ?? 'en',
        startedAt: map['started_at'] as String,
        completedAt: map['completed_at'] as String,
        synced: (map['synced'] as int? ?? 0) == 1,
      );
}
