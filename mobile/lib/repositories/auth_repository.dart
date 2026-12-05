import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../core/database/local_database.dart';
import '../core/network/api_client.dart';
import '../models/user_model.dart';

class AuthRepository {
  final LocalDatabase localDb;
  final ApiClient apiClient;
  final Uuid _uuid = const Uuid();

  AuthRepository({required this.localDb, required this.apiClient});

  Future<UserModel?> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('access_token');
    final userJson = prefs.getString('user_json');
    if (token != null && userJson != null) {
      apiClient.setToken(token);
      return UserModel.fromJson(jsonDecode(userJson) as Map<String, dynamic>);
    }
    return null;
  }

  Future<UserModel> register({
    required String role,
    required String fullName,
    String? email,
    String? phone,
    required String password,
    String? pin,
    String preferredLanguage = 'en',
    int? age,
    String? gender,
    String baselineProfile = 'BEGINNER',
    String? organization,
    String? workerRole,
    String? linkCodeInput,
  }) async {
    try {
      final res = await apiClient.postJson('/api/auth/register', {
        'role': role,
        'full_name': fullName,
        if (email != null && email.isNotEmpty) 'email': email,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
        'password': password,
        if (pin != null && pin.isNotEmpty) 'pin': pin,
        'preferred_language': preferredLanguage,
        if (age != null) 'age': age,
        if (gender != null && gender.isNotEmpty) 'gender': gender,
        'baseline_profile': baselineProfile,
        if (organization != null && organization.isNotEmpty) 'organization': organization,
        if (workerRole != null && workerRole.isNotEmpty) 'worker_role': workerRole,
        if (role == 'caretaker' && linkCodeInput != null && linkCodeInput.isNotEmpty)
          'patient_link_code': linkCodeInput,
      });
      return _saveAuthResponse(res);
    } catch (_) {
      // Offline local profile fallback so elderly user can still start locally
      final now = DateTime.now().toUtc().toIso8601String();
      final userId = _uuid.v4();
      final patientId = role == 'patient' ? _uuid.v4() : null;
      final user = UserModel(
        id: userId,
        role: role,
        fullName: fullName,
        email: email,
        phone: phone,
        preferredLanguage: preferredLanguage,
        patientId: patientId,
        patientLinkCode: role == 'patient' ? 'LOCAL-${userId.substring(0, 6).toUpperCase()}' : null,
      );
      final db = await localDb.database;
      await db.insert('users', {
        'id': userId,
        'role': role,
        'full_name': fullName,
        'email': email,
        'phone': phone,
        'preferred_language': preferredLanguage,
        'created_at': now,
        'updated_at': now,
        'synced': 0,
      });
      if (patientId != null) {
        await db.insert('patients', {
          'id': patientId,
          'user_id': userId,
          'age': age,
          'gender': gender,
          'preferred_language': preferredLanguage,
          'link_code': user.patientLinkCode,
          'baseline_profile': baselineProfile,
          'created_at': now,
          'updated_at': now,
          'synced': 0,
        });
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_json', jsonEncode(user.toJson()));
      return user;
    }
  }

  Future<UserModel> login({
    required String identifier,
    String? password,
    String? pin,
  }) async {
    final res = await apiClient.postJson('/api/auth/login', {
      'identifier': identifier,
      if (password != null && password.isNotEmpty) 'password': password,
      if (pin != null && pin.isNotEmpty) 'pin': pin,
    });
    return _saveAuthResponse(res);
  }

  Future<UserModel> _saveAuthResponse(Map<String, dynamic> res) async {
    final token = res['access_token'] as String;
    final user = UserModel.fromJson(res['user'] as Map<String, dynamic>);
    apiClient.setToken(token);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('access_token', token);
    await prefs.setString('refresh_token', res['refresh_token'] as String);
    await prefs.setString('user_json', jsonEncode(user.toJson()));
    return user;
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('access_token');
    await prefs.remove('refresh_token');
    await prefs.remove('user_json');
    apiClient.setToken(null);
  }
}
