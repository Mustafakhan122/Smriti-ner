class TaskModel {
  final String id;
  final String patientId;
  final String title;
  final String taskDate;
  final String taskTime;
  final String repeatFrequency;
  final String? description;
  final String status; // completed, missed, snoozed, pending
  final String createdAt;
  final String updatedAt;
  final bool synced;

  const TaskModel({
    required this.id,
    required this.patientId,
    required this.title,
    required this.taskDate,
    required this.taskTime,
    this.repeatFrequency = 'daily',
    this.description,
    this.status = 'pending',
    required this.createdAt,
    required this.updatedAt,
    this.synced = false,
  });

  TaskModel copyWith({String? status, bool? synced, String? updatedAt}) => TaskModel(
        id: id,
        patientId: patientId,
        title: title,
        taskDate: taskDate,
        taskTime: taskTime,
        repeatFrequency: repeatFrequency,
        description: description,
        status: status ?? this.status,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        synced: synced ?? this.synced,
      );

  Map<String, dynamic> toDbMap() => {
        'id': id,
        'patient_id': patientId,
        'title': title,
        'task_date': taskDate,
        'task_time': taskTime,
        'repeat_frequency': repeatFrequency,
        'description': description,
        'status': status,
        'created_at': createdAt,
        'updated_at': updatedAt,
        'synced': synced ? 1 : 0,
      };

  factory TaskModel.fromDbMap(Map<String, dynamic> map) => TaskModel(
        id: map['id'] as String,
        patientId: map['patient_id'] as String,
        title: map['title'] as String,
        taskDate: map['task_date'] as String,
        taskTime: map['task_time'] as String,
        repeatFrequency: (map['repeat_frequency'] as String?) ?? 'daily',
        description: map['description'] as String?,
        status: (map['status'] as String?) ?? 'pending',
        createdAt: map['created_at'] as String,
        updatedAt: map['updated_at'] as String,
        synced: (map['synced'] as int? ?? 0) == 1,
      );
}
