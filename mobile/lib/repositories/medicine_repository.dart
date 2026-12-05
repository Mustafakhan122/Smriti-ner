import 'package:uuid/uuid.dart';

import '../core/database/local_database.dart';
import '../core/notifications/notification_service.dart';
import '../core/sync/sync_engine.dart';
import '../models/medicine_model.dart';

/// Separate offline-first repository for Medicine Reminders.
class MedicineRepository {
  final LocalDatabase localDb;
  final SyncEngine syncEngine;
  final NotificationService notifications;
  final Uuid _uuid = const Uuid();

  MedicineRepository({
    required this.localDb,
    required this.syncEngine,
    required this.notifications,
  });

  Future<List<MedicineModel>> listMedicines(String patientId) async {
    final db = await localDb.database;
    final rows = await db.query(
      'medicines',
      where: 'patient_id = ?',
      whereArgs: [patientId],
      orderBy: 'schedule_time ASC',
    );
    return rows.map(MedicineModel.fromDbMap).toList();
  }

  Future<MedicineModel> addMedicine({
    required String patientId,
    required String name,
    required String dosageText,
    required String scheduleTime,
    String frequency = 'daily',
    String? instructions,
  }) async {
    final db = await localDb.database;
    final now = DateTime.now().toUtc().toIso8601String();
    final id = _uuid.v4();
    final med = MedicineModel(
      id: id,
      patientId: patientId,
      name: name,
      dosageText: dosageText,
      scheduleTime: scheduleTime,
      frequency: frequency,
      instructions: instructions,
      createdAt: now,
      updatedAt: now,
      synced: false,
    );
    await db.insert('medicines', med.toDbMap());
    await syncEngine.enqueue(
      clientId: id,
      recordType: 'medicine',
      payload: {
        'id': id,
        'name': name,
        'dosage_text': dosageText,
        'schedule_time': scheduleTime,
        'frequency': frequency,
        if (instructions != null) 'instructions': instructions,
      },
    );
    await notifications.showLocalReminder(
      id: id.hashCode & 0x7fffffff,
      title: 'Medicine Reminder: $name',
      body: '$scheduleTime - $dosageText',
    );
    return med;
  }

  Future<void> markStatus({
    required MedicineModel medicine,
    required String status,
  }) async {
    final db = await localDb.database;
    final now = DateTime.now().toUtc().toIso8601String();
    await db.update(
      'medicines',
      {'today_status': status, 'updated_at': now, 'synced': 0},
      where: 'id = ?',
      whereArgs: [medicine.id],
    );
    await syncEngine.enqueue(
      clientId: _uuid.v4(),
      recordType: 'medicine_log',
      payload: {
        'medicine_id': medicine.id,
        'status': status,
        'scheduled_for': now,
        'actioned_at': now,
      },
    );
  }
}
