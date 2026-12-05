import 'package:uuid/uuid.dart';

import '../core/database/local_database.dart';
import '../core/notifications/notification_service.dart';
import '../core/sync/sync_engine.dart';
import '../models/task_model.dart';

/// Separate offline-first repository for Daily Task Reminders.
class TaskRepository {
  final LocalDatabase localDb;
  final SyncEngine syncEngine;
  final NotificationService notifications;
  final Uuid _uuid = const Uuid();

  TaskRepository({
    required this.localDb,
    required this.syncEngine,
    required this.notifications,
  });

  Future<List<TaskModel>> listTasks(String patientId) async {
    final db = await localDb.database;
    final rows = await db.query(
      'tasks',
      where: 'patient_id = ?',
      whereArgs: [patientId],
      orderBy: 'task_date ASC, task_time ASC',
    );
    return rows.map(TaskModel.fromDbMap).toList();
  }

  Future<TaskModel> addTask({
    required String patientId,
    required String title,
    required String taskDate,
    required String taskTime,
    String repeatFrequency = 'daily',
    String? description,
  }) async {
    final db = await localDb.database;
    final now = DateTime.now().toUtc().toIso8601String();
    final id = _uuid.v4();
    final task = TaskModel(
      id: id,
      patientId: patientId,
      title: title,
      taskDate: taskDate,
      taskTime: taskTime,
      repeatFrequency: repeatFrequency,
      description: description,
      createdAt: now,
      updatedAt: now,
      synced: false,
    );
    await db.insert('tasks', task.toDbMap());
    await syncEngine.enqueue(
      clientId: id,
      recordType: 'task',
      payload: {
        'id': id,
        'title': title,
        'task_date': taskDate,
        'task_time': taskTime,
        'repeat_frequency': repeatFrequency,
        if (description != null) 'description': description,
        'status': 'pending',
      },
    );
    await notifications.showLocalReminder(
      id: id.hashCode & 0x7fffffff,
      title: 'Daily Task: $title',
      body: 'Scheduled at $taskTime',
    );
    return task;
  }

  Future<void> updateStatus(TaskModel task, String status) async {
    final db = await localDb.database;
    final now = DateTime.now().toUtc().toIso8601String();
    await db.update(
      'tasks',
      {'status': status, 'updated_at': now, 'synced': 0},
      where: 'id = ?',
      whereArgs: [task.id],
    );
    await syncEngine.enqueue(
      clientId: _uuid.v4(),
      recordType: 'task_log',
      payload: {
        'task_id': task.id,
        'status': status,
      },
    );
  }
}
