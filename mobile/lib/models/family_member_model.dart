class FamilyMemberModel {
  final String id;
  final String patientId;
  final String name;
  final String relationshipLabel;
  final String? nickname;
  final String? localPhotoPath;
  final String? voiceNotePath;
  final String? pronunciationHint;
  final String? notes;
  final String createdAt;
  final String updatedAt;
  final bool synced;

  const FamilyMemberModel({
    required this.id,
    required this.patientId,
    required this.name,
    required this.relationshipLabel,
    this.nickname,
    this.localPhotoPath,
    this.voiceNotePath,
    this.pronunciationHint,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
    this.synced = false,
  });

  Map<String, dynamic> toDbMap() => {
        'id': id,
        'patient_id': patientId,
        'name': name,
        'relationship_label': relationshipLabel,
        'nickname': nickname,
        'local_photo_path': localPhotoPath,
        'voice_note_path': voiceNotePath,
        'pronunciation_hint': pronunciationHint,
        'notes': notes,
        'created_at': createdAt,
        'updated_at': updatedAt,
        'synced': synced ? 1 : 0,
      };

  factory FamilyMemberModel.fromDbMap(Map<String, dynamic> map) => FamilyMemberModel(
        id: map['id'] as String,
        patientId: map['patient_id'] as String,
        name: map['name'] as String,
        relationshipLabel: map['relationship_label'] as String,
        nickname: map['nickname'] as String?,
        localPhotoPath: map['local_photo_path'] as String?,
        voiceNotePath: map['voice_note_path'] as String?,
        pronunciationHint: map['pronunciation_hint'] as String?,
        notes: map['notes'] as String?,
        createdAt: map['created_at'] as String,
        updatedAt: map['updated_at'] as String,
        synced: (map['synced'] as int? ?? 0) == 1,
      );
}
