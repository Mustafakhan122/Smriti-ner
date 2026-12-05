import 'package:uuid/uuid.dart';

import '../core/database/local_database.dart';
import '../core/sync/sync_engine.dart';
import '../models/dda_profile_model.dart';
import '../models/game_session_model.dart';
import '../services/dda_service.dart';

/// Offline-first repository for cognitive game sessions, scores, and local DDA.
class GameRepository {
  final LocalDatabase localDb;
  final SyncEngine syncEngine;
  final DdaService ddaService;
  final Uuid _uuid = const Uuid();

  GameRepository({
    required this.localDb,
    required this.syncEngine,
    required this.ddaService,
  });

  Future<DdaProfileModel> getActiveProfile(String patientId, String gameSlug) async {
    final db = await localDb.database;
    final rows = await db.query(
      'dda_configurations',
      where: 'game_slug = ? AND patient_id = ?',
      whereArgs: [gameSlug, patientId],
      limit: 1,
    );
    if (rows.isEmpty) {
      return DdaProfileModel.fromBaseline(gameSlug, DifficultyLevel.BEGINNER);
    }
    final r = rows.first;
    final diffName = r['current_difficulty'] as String;
    final level = DifficultyLevel.values.firstWhere(
      (e) => e.name == diffName,
      orElse: () => DifficultyLevel.BEGINNER,
    );
    return DdaProfileModel(
      gameSlug: gameSlug,
      difficulty: level,
      gridRows: (r['grid_rows'] as num).toInt(),
      gridCols: (r['grid_cols'] as num).toInt(),
      itemCount: (r['item_count'] as num).toInt(),
      timeLimitSec: (r['time_limit_sec'] as num).toInt(),
      choicesCount: (r['choices_count'] as num).toInt(),
      distractorsCount: (r['distractors_count'] as num).toInt(),
      rounds: (r['rounds'] as num).toInt(),
      sequenceLength: (r['sequence_length'] as num).toInt(),
      reason: r['last_reason'] as String,
    );
  }

  Future<DdaProfileModel> saveSessionAndAdjustDda({
    required String patientId,
    required String gameSlug,
    required DifficultyLevel difficulty,
    required int durationSeconds,
    required int attempts,
    required double accuracy,
    required double score,
    double maxScore = 100.0,
    String completionStatus = 'completed',
    String languageCode = 'en',
  }) async {
    final db = await localDb.database;
    final now = DateTime.now().toUtc().toIso8601String();
    final sessionId = _uuid.v4();

    final session = GameSessionModel(
      id: sessionId,
      patientId: patientId,
      gameSlug: gameSlug,
      difficulty: difficulty.name,
      durationSeconds: durationSeconds,
      attempts: attempts,
      accuracy: accuracy,
      score: score,
      maxScore: maxScore,
      completionStatus: completionStatus,
      languageCode: languageCode,
      startedAt: now,
      completedAt: now,
      synced: false,
    );

    await db.insert('game_sessions', session.toDbMap());
    await db.insert('game_scores', {
      'id': _uuid.v4(),
      'session_id': sessionId,
      'patient_id': patientId,
      'game_slug': gameSlug,
      'score': score,
      'accuracy': accuracy,
      'recorded_at': now,
      'synced': 0,
    });

    await syncEngine.enqueue(
      clientId: sessionId,
      recordType: 'game_session',
      payload: {
        'id': sessionId,
        'game_slug': gameSlug,
        'difficulty': difficulty.name,
        'duration_seconds': durationSeconds,
        'attempts': attempts,
        'accuracy': accuracy,
        'score': score,
        'max_score': maxScore,
        'completion_status': completionStatus,
        'language_code': languageCode,
        'started_at': now,
        'completed_at': now,
      },
    );

    final recentRows = await db.query(
      'game_sessions',
      where: 'patient_id = ? AND game_slug = ?',
      whereArgs: [patientId, gameSlug],
      orderBy: 'started_at DESC',
      limit: 3,
    );
    final recent = recentRows.map(GameSessionModel.fromDbMap).toList();
    final nextProfile = ddaService.evaluateNextProfile(
      gameSlug: gameSlug,
      currentDifficulty: difficulty,
      recentSessions: recent,
    );

    await db.rawInsert(
      '''
      INSERT OR REPLACE INTO dda_configurations (
        game_slug, patient_id, current_difficulty, grid_rows, grid_cols,
        item_count, time_limit_sec, choices_count, distractors_count,
        rounds, sequence_length, last_reason, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
      ''',
      [
        gameSlug,
        patientId,
        nextProfile.difficulty.name,
        nextProfile.gridRows,
        nextProfile.gridCols,
        nextProfile.itemCount,
        nextProfile.timeLimitSec,
        nextProfile.choicesCount,
        nextProfile.distractorsCount,
        nextProfile.rounds,
        nextProfile.sequenceLength,
        nextProfile.reason,
        now,
      ],
    );

    return nextProfile;
  }
}
