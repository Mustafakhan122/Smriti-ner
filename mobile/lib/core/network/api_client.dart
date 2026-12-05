import 'dart:convert';
import 'package:http/http.dart' as http;

import '../constants/app_constants.dart';

/// Lightweight HTTP client with bearer token injection and clear offline error handling.
class ApiClient {
  final String baseUrl;
  final http.Client _http;
  String? _accessToken;

  ApiClient({String? baseUrl, http.Client? httpClient})
      : baseUrl = baseUrl ?? AppConstants.defaultApiBaseUrl,
        _http = httpClient ?? http.Client();

  void setToken(String? token) {
    _accessToken = token;
  }

  String? get token => _accessToken;

  Map<String, String> _headers() {
    final headers = {'Content-Type': 'application/json'};
    if (_accessToken != null && _accessToken!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_accessToken';
    }
    return headers;
  }

  Future<Map<String, dynamic>> postJson(
    String path,
    Map<String, dynamic> body, {
    Duration timeout = const Duration(seconds: 12),
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final response = await _http
        .post(uri, headers: _headers(), body: jsonEncode(body))
        .timeout(timeout);
    final decoded = response.body.isNotEmpty
        ? jsonDecode(response.body) as Map<String, dynamic>
        : <String, dynamic>{};
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        statusCode: response.statusCode,
        message: (decoded['detail'] as String?) ?? 'Request failed',
      );
    }
    return decoded;
  }

  Future<dynamic> getJson(
    String path, {
    Duration timeout = const Duration(seconds: 12),
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final response = await _http.get(uri, headers: _headers()).timeout(timeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(statusCode: response.statusCode, message: 'Request failed');
    }
    return response.body.isNotEmpty ? jsonDecode(response.body) : {};
  }
}

class ApiException implements Exception {
  final int statusCode;
  final String message;

  ApiException({required this.statusCode, required this.message});

  @override
  String toString() => 'ApiException($statusCode): $message';
}
