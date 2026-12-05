import 'package:flutter_test/flutter_test.dart';
import 'package:smriti_ner/core/database/local_database.dart';
import 'package:smriti_ner/core/network/api_client.dart';
import 'package:smriti_ner/core/notifications/notification_service.dart';
import 'package:smriti_ner/core/sync/sync_engine.dart';
import 'package:smriti_ner/models/dda_profile_model.dart';
import 'package:smriti_ner/repositories/family_repository.dart';
import 'package:smriti_ner/repositories/game_repository.dart';
import 'package:smriti_ner/repositories/medicine_repository.dart';
import 'package:smriti_ner/repositories/task_repository.dart';
import 'package:smriti_ner/services/dda_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  test('Offline SQLite stores games, medicines, tasks, and family members in sync_queue', () async {
    final localDb = LocalDatabase(databaseFactory: databaseFactoryFfi, dbPath: inMemoryDatabasePath);
    final apiClient = ApiClient(baseUrl: 'http://localhost:8000');
    final syncEngine = SyncEngine(
      localDb: localDb,
      apiClient: apiClient,
      connectivityChecker: () async => false,
    );

    final medRepo = MedicineRepository(localDb: localDb, syncEngine: syncEngine, notifications: NotificationService());
    final taskRepo = TaskRepository(localDb: localDb, syncEngine: syncEngine, notifications: NotificationService());
    final famRepo = FamilyRepository(localDb: localDb, syncEngine: syncEngine);
    final gameRepo = GameRepository(localDb: localDb, syncEngine: syncEngine, ddaService: DdaService());

    await medRepo.addMedicine(patientId: 'p1', name: 'Vitamin D', dosageText: '1 tab', scheduleTime: '08:00');
    await taskRepo.addTask(patientId: 'p1', title: 'Morning Walk', taskDate: '2026-12-04', taskTime: '07:00');
    await famRepo.addMember(patientId: 'p1', name: 'Rina', relationshipLabel: 'Daughter');
    await gameRepo.saveSessionAndAdjustDda(
      patientId: 'p1',
      gameSlug: 'word_puzzle',
      difficulty: DifficultyLevel.BEGINNER,
      durationSeconds: 90,
      attempts: 4,
      accuracy: 90,
      score: 90,
    );

    expect(await syncEngine.pendingCount(), 4);
    expect((await medRepo.listMedicines('p1')).length, 1);
    expect((await taskRepo.listTasks('p1')).length, 1);
    expect((await famRepo.listMembers('p1')).length, 1);

    await localDb.close();
  });
}
