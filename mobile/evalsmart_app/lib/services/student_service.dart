import 'dart:convert';

import 'package:http/http.dart' as http;

import 'package:evalsmart_app/config/api.dart';

class StudentService {
  // =========================================================
  // BASE URL
  // =========================================================

  static String get baseUrl =>
      ApiConfig.baseUrl.replaceAll('/accounts', '');

  // =========================================================
  // HEADERS
  // =========================================================

  static Map<String, String> _headers(
    String token,
  ) {
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  // =========================================================
  // CLEAN ERROR MESSAGE
  // =========================================================

  static String _getErrorMessage(
    http.Response response,
  ) {
    try {
      final decoded = jsonDecode(response.body);

      if (decoded is Map) {
        if (decoded['error'] != null) {
          return decoded['error'].toString();
        }

        if (decoded['detail'] != null) {
          return decoded['detail'].toString();
        }

        if (decoded['message'] != null) {
          return decoded['message'].toString();
        }

        for (final value in decoded.values) {
          if (value is List && value.isNotEmpty) {
            return value.first.toString();
          }

          if (value != null) {
            return value.toString();
          }
        }
      }
    } catch (_) {
      // If backend returns HTML or non-JSON,
      // show a cleaner message instead of the full HTML page.
    }

    if (response.statusCode == 404) {
      return 'API endpoint not found.';
    }

    if (response.statusCode == 401) {
      return 'Your session has expired. Please log in again.';
    }

    if (response.statusCode == 403) {
      return 'You do not have permission to perform this action.';
    }

    if (response.statusCode >= 500) {
      return 'Server error. Please try again.';
    }

    return 'Request failed. Status code: ${response.statusCode}';
  }

  // =========================================================
  // MY SUBJECTS
  // GET /api/subjects/my-subjects/
  // =========================================================

  static Future<List<Map<String, dynamic>>> getMySubjects({
    required String token,
  }) async {
    final response = await http.get(
      Uri.parse(
        '$baseUrl/subjects/my-subjects/',
      ),
      headers: _headers(token),
    );

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);

      if (decoded is List) {
        return decoded
            .map(
              (item) => Map<String, dynamic>.from(item),
            )
            .toList();
      }

      return [];
    }

    throw Exception(
      _getErrorMessage(response),
    );
  }

  // =========================================================
  // ENROLL USING INVITATION CODE
  // POST /api/subjects/enroll/
  // =========================================================

  static Future<Map<String, dynamic>> enrollSubject({
    required String token,
    required String invitationCode,
  }) async {
    final response = await http.post(
      Uri.parse(
        '$baseUrl/subjects/enroll/',
      ),
      headers: _headers(token),
      body: jsonEncode({
        'invitation_code': invitationCode,
      }),
    );

    if (response.statusCode == 200 ||
        response.statusCode == 201) {
      final decoded = jsonDecode(response.body);

      if (decoded is Map) {
        return Map<String, dynamic>.from(
          decoded,
        );
      }

      return {
        'message': 'Successfully enrolled in subject.',
      };
    }

    throw Exception(
      _getErrorMessage(response),
    );
  }

  // =========================================================
  // UNENROLL SUBJECT
  // DELETE /api/subjects/<subject_id>/unenroll/
  // =========================================================

  static Future<Map<String, dynamic>> unenrollSubject({
    required String token,
    required int subjectId,
  }) async {
    final response = await http.delete(
      Uri.parse(
        '$baseUrl/subjects/$subjectId/unenroll/',
      ),
      headers: _headers(token),
    );

    if (response.statusCode == 200 ||
        response.statusCode == 204) {
      if (response.body.trim().isEmpty) {
        return {
          'message': 'Successfully unenrolled from subject.',
        };
      }

      final decoded = jsonDecode(response.body);

      if (decoded is Map) {
        return Map<String, dynamic>.from(
          decoded,
        );
      }

      return {
        'message': 'Successfully unenrolled from subject.',
      };
    }

    throw Exception(
      _getErrorMessage(response),
    );
  }

  // =========================================================
  // STUDENT NOTIFICATIONS
  // GET /api/subjects/notifications/
  // =========================================================

  static Future<List<Map<String, dynamic>>> getNotifications({
    required String token,
  }) async {
    final response = await http.get(
      Uri.parse(
        '$baseUrl/subjects/notifications/',
      ),
      headers: _headers(token),
    );

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);

      if (decoded is List) {
        return decoded
            .map(
              (item) => Map<String, dynamic>.from(item),
            )
            .toList();
      }

      return [];
    }

    throw Exception(
      _getErrorMessage(response),
    );
  }

  // =========================================================
  // ACCEPT SUBJECT INVITATION
  // POST /api/subjects/notifications/<id>/accept/
  // =========================================================

  static Future<Map<String, dynamic>> acceptInvitation({
    required String token,
    required int invitationId,
  }) async {
    final response = await http.post(
      Uri.parse(
        '$baseUrl/subjects/notifications/'
        '$invitationId/accept/',
      ),
      headers: _headers(token),
    );

    if (response.statusCode == 200 ||
        response.statusCode == 201) {
      if (response.body.trim().isEmpty) {
        return {
          'message': 'Invitation accepted.',
        };
      }

      final decoded = jsonDecode(response.body);

      if (decoded is Map) {
        return Map<String, dynamic>.from(
          decoded,
        );
      }

      return {
        'message': 'Invitation accepted.',
      };
    }

    throw Exception(
      _getErrorMessage(response),
    );
  }

  // =========================================================
  // REJECT SUBJECT INVITATION
  // POST /api/subjects/notifications/<id>/reject/
  // =========================================================

  static Future<Map<String, dynamic>> rejectInvitation({
    required String token,
    required int invitationId,
  }) async {
    final response = await http.post(
      Uri.parse(
        '$baseUrl/subjects/notifications/'
        '$invitationId/reject/',
      ),
      headers: _headers(token),
    );

    if (response.statusCode == 200 ||
        response.statusCode == 204) {
      if (response.body.trim().isEmpty) {
        return {
          'message': 'Invitation rejected.',
        };
      }

      final decoded = jsonDecode(response.body);

      if (decoded is Map) {
        return Map<String, dynamic>.from(
          decoded,
        );
      }

      return {
        'message': 'Invitation rejected.',
      };
    }

    throw Exception(
      _getErrorMessage(response),
    );
  }

  // =========================================================
  // ACADEMIC TEST CALENDAR
  // GET /api/exams/student/calendar/
  // =========================================================

  static Future<List<Map<String, dynamic>>> getAcademicCalendar({
    required String token,
  }) async {
    final response = await http.get(
      Uri.parse(
        '$baseUrl/exams/student/calendar/',
      ),
      headers: _headers(token),
    );

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);

      if (decoded is List) {
        return decoded
            .map(
              (item) => Map<String, dynamic>.from(item),
            )
            .toList();
      }

      return [];
    }

    throw Exception(
      _getErrorMessage(response),
    );
  }

  // =========================================================
  // STUDENT ACADEMIC TEST DETAIL
  // GET /api/exams/student/tests/<test_id>/
  // =========================================================

  static Future<Map<String, dynamic>> getAcademicTestDetail({
    required String token,
    required int testId,
  }) async {
    final response = await http.get(
      Uri.parse(
        '$baseUrl/exams/student/tests/$testId/',
      ),
      headers: _headers(token),
    );

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);

      if (decoded is Map) {
        return Map<String, dynamic>.from(
          decoded,
        );
      }

      throw Exception(
        'Invalid test information received from server.',
      );
    }

    throw Exception(
      _getErrorMessage(response),
    );
  }
}