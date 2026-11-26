import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';

class ApiException implements Exception {
  final String message;
  final int statusCode;

  ApiException(this.message, this.statusCode);

  @override
  String toString() => message;
}

class ApiClient {
  static const _tokenKey = 'recupera_jwt_token';

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  Future<Map<String, String>> _headers({bool authenticated = true}) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
    };
    if (authenticated) {
      final token = await getToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/api/users/login'),
      headers: await _headers(authenticated: false),
      body: jsonEncode({
        'email': email.trim().toLowerCase(),
        'password': password,
      }),
    );

    final data = _decodeJson(response);
    if (response.statusCode >= 400 || data['token'] == null) {
      throw ApiException(
        data['message']?.toString() ?? 'Correo o contraseña incorrectos.',
        response.statusCode,
      );
    }

    final user = data['user'] as Map<String, dynamic>?;
    if (user?['role'] == 'professional') {
      throw ApiException(
        'Las cuentas profesionales deben ingresar al Panel Médico en la web (/profesional).',
        403,
      );
    }

    await saveToken(data['token'].toString());
    return data;
  }

  Future<Map<String, dynamic>> getSession() async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/app-session'),
      headers: await _headers(),
    );
    return _handleJson(response);
  }

  Future<Map<String, dynamic>> getDailyLogs() async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/daily-logs'),
      headers: await _headers(),
    );
    return _handleJson(response);
  }

  Future<Map<String, dynamic>> postDailyLogAction(Map<String, dynamic> body) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/api/daily-logs'),
      headers: await _headers(),
      body: jsonEncode(body),
    );
    return _handleJson(response);
  }

  Future<Map<String, dynamic>> getAssistantHistory() async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/assistant'),
      headers: await _headers(),
    );
    return _handleJson(response);
  }

  Future<Map<String, dynamic>> clearAssistantHistory() async {
    final response = await http.delete(
      Uri.parse('${ApiConfig.baseUrl}/api/assistant'),
      headers: await _headers(),
    );
    return _handleJson(response);
  }

  Future<Map<String, dynamic>> askAssistant(String message) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/api/assistant'),
      headers: await _headers(),
      body: jsonEncode({'message': message}),
    );
    return _handleJson(response);
  }

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> body) async {
    final response = await http.patch(
      Uri.parse('${ApiConfig.baseUrl}/api/profile'),
      headers: await _headers(),
      body: jsonEncode(body),
    );
    return _handleJson(response);
  }

  Map<String, dynamic> _decodeJson(http.Response response) {
    final raw = response.body.trim();
    if (raw.isEmpty) {
      throw ApiException(
        'El servidor respondió vacío (HTTP ${response.statusCode}) en ${response.request?.url}. Verifica que API_BASE_URL use https:// y no http://.',
        response.statusCode,
      );
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
      throw ApiException('Respuesta inesperada (HTTP ${response.statusCode}).', response.statusCode);
    } on FormatException {
      final preview = raw.length > 120 ? raw.substring(0, 120) : raw;
      throw ApiException(
        'Respuesta inválida (HTTP ${response.statusCode}): $preview',
        response.statusCode,
      );
    }
  }

  Map<String, dynamic> _handleJson(http.Response response) {
    final decoded = _decodeJson(response);
    if (response.statusCode >= 400) {
      throw ApiException(
        decoded['error']?.toString() ?? 'Error en la solicitud (HTTP ${response.statusCode}).',
        response.statusCode,
      );
    }
    return decoded;
  }
}
