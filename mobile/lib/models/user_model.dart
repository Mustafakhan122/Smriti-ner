class UserModel {
  final String id;
  final String role;
  final String fullName;
  final String? email;
  final String? phone;
  final String preferredLanguage;
  final String? patientId;
  final String? patientLinkCode;
  final String? caretakerId;

  const UserModel({
    required this.id,
    required this.role,
    required this.fullName,
    this.email,
    this.phone,
    this.preferredLanguage = 'en',
    this.patientId,
    this.patientLinkCode,
    this.caretakerId,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        id: json['id'] as String,
        role: json['role'] as String,
        fullName: json['full_name'] as String,
        email: json['email'] as String?,
        phone: json['phone'] as String?,
        preferredLanguage: (json['preferred_language'] as String?) ?? 'en',
        patientId: json['patient_id'] as String?,
        patientLinkCode: json['patient_link_code'] as String?,
        caretakerId: json['caretaker_id'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'role': role,
        'full_name': fullName,
        'email': email,
        'phone': phone,
        'preferred_language': preferredLanguage,
        'patient_id': patientId,
        'patient_link_code': patientLinkCode,
        'caretaker_id': caretakerId,
      };
}
