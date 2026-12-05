import 'package:uuid/uuid.dart';

import '../core/database/local_database.dart';
import '../core/sync/sync_engine.dart';
import '../models/family_member_model.dart';

/// Offline-first repository for the private verified Family Memory dataset.
class FamilyRepository {
  final LocalDatabase localDb;
  final SyncEngine syncEngine;
  final Uuid _uuid = const Uuid();

  FamilyRepository({required this.localDb, required this.syncEngine});

  Future<List<FamilyMemberModel>> listMembers(String patientId) async {
    final db = await localDb.database;
    final rows = await db.query(
      'family_members',
      where: 'patient_id = ?',
      whereArgs: [patientId],
      orderBy: 'created_at ASC',
    );
    return rows.map(FamilyMemberModel.fromDbMap).toList();
  }

  Future<FamilyMemberModel> addMember({
    required String patientId,
    required String name,
    required String relationshipLabel,
    String? nickname,
    String? localPhotoPath,
    String? voiceNotePath,
    String? pronunciationHint,
    String? notes,
  }) async {
    final db = await localDb.database;
    final now = DateTime.now().toUtc().toIso8601String();
    final id = _uuid.v4();
    final member = FamilyMemberModel(
      id: id,
      patientId: patientId,
      name: name,
      relationshipLabel: relationshipLabel,
      nickname: nickname,
      localPhotoPath: localPhotoPath,
      voiceNotePath: voiceNotePath,
      pronunciationHint: pronunciationHint,
      notes: notes,
      createdAt: now,
      updatedAt: now,
      synced: false,
    );
    await db.insert('family_members', member.toDbMap());
    await syncEngine.enqueue(
      clientId: id,
      recordType: 'family_member',
      payload: {
        'id': id,
        'name': name,
        'relationship_label': relationshipLabel,
        if (nickname != null) 'nickname': nickname,
        if (pronunciationHint != null) 'pronunciation_hint': pronunciationHint,
        if (notes != null) 'notes': notes,
      },
    );
    return member;
  }
}
