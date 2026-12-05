class MedicineModel {
  final String id;
  final String patientId;
  final String name;
  final String dosageText;
  final String scheduleTime;
  final String frequency;
  final String? startDate;
  final String? endDate;
  final String? instructions;
  final String todayStatus;
  final String createdAt;
  final String updatedAt;
  final bool synced;

  const MedicineModel({
    required this.id,
    required this.patientId,
    required this.name,
    required this.dosageText,
    required this.scheduleTime,
    this.frequency = 'daily',
    this.startDate,
    this.endDate,
    this.instructions,
    this.todayStatus = 'pending',
    required this.createdAt,
    required this.updatedAt,
    this.synced = false,
  });

  MedicineModel copyWith({String? todayStatus, bool? synced, String? updatedAt}) => MedicineModel(
        id: id,
        patientId: patientId,
        name: name,
        dosageText: dosageText,
        scheduleTime: scheduleTime,
        frequency: frequency,
        startDate: startDate,
        endDate: endDate,
        instructions: instructions,
        todayStatus: todayStatus ?? this.todayStatus,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        synced: synced ?? this.synced,
      );

  Map<String, dynamic> toDbMap() => {
        'id': id,
        'patient_id': patientId,
        'name': name,
        'dosage_text': dosageText,
        'schedule_time': scheduleTime,
        'frequency': frequency,
        'start_date': startDate,
        'end_date': endDate,
        'instructions': instructions,
        'today_status': todayStatus,
        'created_at': createdAt,
        'updated_at': updatedAt,
        'synced': synced ? 1 : 0,
      };

  factory MedicineModel.fromDbMap(Map<String, dynamic> map) => MedicineModel(
        id: map['id'] as String,
        patientId: map['patient_id'] as String,
        name: map['name'] as String,
        dosageText: map['dosage_text'] as String,
        scheduleTime: map['schedule_time'] as String,
        frequency: (map['frequency'] as String?) ?? 'daily',
        startDate: map['start_date'] as String?,
        endDate: map['end_date'] as String?,
        instructions: map['instructions'] as String?,
        todayStatus: (map['today_status'] as String?) ?? 'pending',
        createdAt: map['created_at'] as String,
        updatedAt: map['updated_at'] as String,
        synced: (map['synced'] as int? ?? 0) == 1,
      );
}
