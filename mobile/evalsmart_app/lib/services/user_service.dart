import 'dart:convert';

import 'package:http/http.dart' as http;

import 'package:evalsmart_app/config/api.dart';

class UserService {
  static String get baseUrl => ApiConfig.baseUrl;

  static Map<String, String> _authHeaders(String token) {
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  // =========================
  // GET USERS
  // =========================

  static Future<List<Map<String, dynamic>>> getUsers(
    String token,
  ) async {
    final response = await http.get(
      Uri.parse('$baseUrl/users/'),
      headers: _authHeaders(token),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      if (data is List) {
        return data
            .map<Map<String, dynamic>>(
              (user) => Map<String, dynamic>.from(user),
            )
            .toList();
      }

      throw Exception('Invalid users response.');
    }

    throw Exception(
      'Failed to load users: '
      '${response.statusCode} ${response.body}',
    );
  }

  // =========================
  // CREATE USER
  // =========================

  static Future<Map<String, dynamic>> createUser({
    required String token,
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    required String role,
    required bool isActive,
    int? departmentId,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/users/'),
      headers: _authHeaders(token),
      body: jsonEncode({
        'first_name': firstName,
        'last_name': lastName,
        'email': email,
        'password': password,
        'role': role,
        'department': departmentId,
        'is_active': isActive,
      }),
    );

    if (response.statusCode == 201) {
      return Map<String, dynamic>.from(
        jsonDecode(response.body),
      );
    }

    throw Exception(
      'Failed to create user: '
      '${response.statusCode} ${response.body}',
    );
  }

  // =========================
  // UPDATE USER
  // =========================

  static Future<Map<String, dynamic>> updateUser({
    required String token,
    required int id,
    required String firstName,
    required String lastName,
    required String email,
    required String role,
    required bool isActive,
  }) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/users/$id/'),
      headers: _authHeaders(token),
      body: jsonEncode({
        'first_name': firstName,
        'last_name': lastName,
        'email': email,
        'role': role,
        'is_active': isActive,
      }),
    );

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(
        jsonDecode(response.body),
      );
    }

    throw Exception(
      'Failed to update user: '
      '${response.statusCode} ${response.body}',
    );
  }

  // =========================
  // DELETE USER
  // =========================

  static Future<void> deleteUser({
    required String token,
    required int id,
  }) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/users/$id/'),
      headers: _authHeaders(token),
    );

    if (response.statusCode != 204) {
      throw Exception(
        'Failed to delete user: '
        '${response.statusCode} ${response.body}',
      );
    }
  }


  // =========================
  // CONVERT APPLICANT TO STUDENT
  // =========================

  static Future<Map<String, dynamic>> convertApplicantToStudent({
    required String token,
    required int userId,
    required String studentNumber,
    required int departmentId,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/users/$userId/convert-to-student/'),
      headers: _authHeaders(token),
      body: jsonEncode({
        'student_number': studentNumber,
        'department': departmentId,
      }),
    );

    final data = response.body.isNotEmpty
        ? jsonDecode(response.body)
        : <String, dynamic>{};

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(data);
    }

    final message = data is Map
        ? (data['error'] ?? data.toString()).toString()
        : response.body;

    throw Exception(message);
  }

  // =========================
  // SEND STUDENT LOGIN
  // =========================

  static Future<Map<String, dynamic>> sendStudentAccount({
    required String token,
    required int userId,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/users/$userId/send-student-account/'),
      headers: _authHeaders(token),
    );

    final data = response.body.isNotEmpty
        ? jsonDecode(response.body)
        : <String, dynamic>{};

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(data);
    }

    final message = data is Map
        ? (data['error'] ?? data.toString()).toString()
        : response.body;

    throw Exception(message);
  }

  // =========================
  // ADMIN ACTIVITY LOGS
  // =========================

  static Future<List<Map<String, dynamic>>> getActivityLogs(
    String token, {
    int limit = 20,
  }) async {
    final response = await http.get(
      Uri.parse(
        '$baseUrl/activity-logs/?limit=$limit',
      ),
      headers: _authHeaders(token),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      if (data is List) {
        return data
            .map<Map<String, dynamic>>(
              (item) => Map<String, dynamic>.from(item),
            )
            .toList();
      }

      throw Exception(
        'Invalid activity logs response.',
      );
    }

    throw Exception(
      'Failed to load activity logs: '
      '${response.statusCode} ${response.body}',
    );
  }

  // =========================
  // DEPARTMENTS
  // =========================

  static Future<List<dynamic>> getDepartments(
    String token,
  ) async {
    final response = await http.get(
      Uri.parse('$baseUrl/departments/'),
      headers: _authHeaders(token),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }

    throw Exception(
      'Failed to load departments.',
    );
  }
}
