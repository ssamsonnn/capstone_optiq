import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show ValueNotifier;

import 'package:http/http.dart' as http;

import 'package:evalsmart_app/config/api.dart';

class AuthService {
  static String get baseUrl => ApiConfig.baseUrl;
  static final profilePhotoChanges = ValueNotifier<int>(0);

  static Future<Uri> getRequirementDownloadUrl(String token, String linkPath) async {
    final base = Uri.parse(baseUrl);
    final endpoint = base.resolve(linkPath);
    if (endpoint.origin != base.origin ||
        !RegExp(r'^/api/accounts/requirements/\d+/document-link/$').hasMatch(endpoint.path)) {
      throw Exception('Invalid document link.');
    }
    final response = await http.post(
      endpoint,
      headers: {'Authorization': 'Bearer $token'},
    ).timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) {
      throw Exception('Unable to access this document.');
    }
    final download = Uri.parse(jsonDecode(response.body)['url'] as String);
    if (download.origin != base.origin ||
        !download.path.startsWith(endpoint.path.replaceFirst('document-link/', 'download/'))) {
      throw Exception('Invalid download address.');
    }
    return download;
  }

  // =========================================================
  // LOGIN
  // =========================================================

  static Future<Map<String, dynamic>> login(
    String username,
    String password,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/login/'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'username': username, 'password': password}),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }

      if (response.statusCode == 429) {
        final seconds = int.tryParse(response.headers['retry-after'] ?? '') ?? 60;
        throw Exception('Too many sign-in attempts. Please wait $seconds seconds and try again.');
      }

      if (response.statusCode == 401) {
        throw Exception('Invalid username or password.');
      }

      throw Exception(
        'Login failed. '
        'Please try again.',
      );
    } on http.ClientException {
      throw Exception(
        'Unable to connect to '
        'the server. Please try '
        'again later.',
      );
    } catch (e) {
      final message = e.toString();

      if (message.contains('Too many sign-in attempts.')) {
        rethrow;
      }

      if (message.contains('Invalid username or password.')) {
        throw Exception('Invalid username or password.');
      }

      if (message.contains('Login failed. Please try again.')) {
        throw Exception('Login failed. Please try again.');
      }

      if (message.contains('Failed to fetch') ||
          message.contains('ClientFailed')) {
        throw Exception(
          'Unable to connect to '
          'the server. Please try '
          'again later.',
        );
      }

      throw Exception(
        'Something went wrong. '
        'Please try again.',
      );
    }
  }

  // =========================================================
  // REGISTER
  // =========================================================

  static Future<Map<String, dynamic>> register({
    required String username,
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    required String middleName,
    required String suffix,
    required String birthDate,
    required String birthPlace,
    required String sex,
    required String civilStatus,
    required String nationality,
    required String mobileNumber,
    required String addressLine,
    required String barangay,
    required String cityMunicipality,
    required String province,
    required String postalCode,
    required String applicantType,
    required String lrn,
    required String lastSchoolAttended,
    required String lastSchoolAddress,
    required String yearGraduated,
    required String guardianName,
    required String guardianRelationship,
    required String guardianContactNumber,
    required String guardianEmail,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/register/'),
      headers: {
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'username': username,
        'first_name': firstName,
        'last_name': lastName,
        'email': email,
        'password': password,

        'middle_name': middleName,
        'suffix': suffix,
        'birth_date': birthDate,
        'birth_place': birthPlace,
        'sex': sex,
        'civil_status': civilStatus,
        'nationality': nationality,

        'mobile_number': mobileNumber,
        'address_line': addressLine,
        'barangay': barangay,
        'city_municipality': cityMunicipality,
        'province': province,
        'postal_code': postalCode,

        'applicant_type': applicantType,
        'lrn': lrn,
        'last_school_attended': lastSchoolAttended,
        'last_school_address': lastSchoolAddress,
        'year_graduated': yearGraduated,

        'guardian_name': guardianName,
        'guardian_relationship': guardianRelationship,
        'guardian_contact_number': guardianContactNumber,
        'guardian_email': guardianEmail,
      }),
    );

    if (response.statusCode == 201) {
      return Map<String, dynamic>.from(
        jsonDecode(response.body),
      );
    }

    String message = 'Registration failed.';

    try {
      final decoded = jsonDecode(response.body);

      if (decoded is Map) {
        final parts = <String>[];

        decoded.forEach((key, value) {
          if (value is List) {
            parts.add(
              '$key: ${value.join(', ')}',
            );
          } else {
            parts.add(
              '$key: $value',
            );
          }
        });

        if (parts.isNotEmpty) {
          message = parts.join('\n');
        }
      }
    } catch (_) {
      if (response.body.trim().isNotEmpty) {
        message = response.body.trim();
      }
    }

    throw Exception(message);
  }

  // =========================================================
  // USERS
  // =========================================================

  static Future<List<dynamic>> getUsers(String token) async {
    final response = await http.get(
      Uri.parse('$baseUrl/users/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }

    throw Exception(
      'Failed to load users: '
      '${response.body}',
    );
  }

  // =========================================================
  // INSTRUCTORS
  // =========================================================

  static Future<List<dynamic>> getInstructors(String token) async {
    final response = await http.get(
      Uri.parse('$baseUrl/instructors/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }

    throw Exception(
      'Failed to load instructors: '
      '${response.body}',
    );
  }

  // =========================================================
  // STUDENTS
  // =========================================================

  static Future<List<dynamic>> getStudents(String token) async {
    final response = await http.get(
      Uri.parse('$baseUrl/students/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }

    throw Exception(
      'Failed to load students: '
      '${response.body}',
    );
  }

  static Future<List<dynamic>> getApplicants(String token) async {
    final response = await http.get(
      Uri.parse('$baseUrl/applicants/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }

    throw Exception('Failed to load applicants: ${response.body}');
  }

  // =========================================================
  // SUBJECTS
  // =========================================================

  static Future<List<dynamic>> getSubjects(String token) async {
    final response = await http.get(
      Uri.parse('$baseUrl/subjects/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }

    throw Exception(
      'Failed to load subjects: '
      '${response.body}',
    );
  }

  static Future<Map<String, dynamic>> createSubject(
    String token, {
    required String code,
    required String name,
    required int instructorId,
    String schedule = '',
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/subjects/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'code': code,
        'name': name,
        'instructor': instructorId,
        'schedule': schedule,
      }),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 201) {
      return data;
    }

    throw Exception(_extractError(data, 'Failed to create subject.'));
  }

  static Future<Map<String, dynamic>> updateSubject(
    String token,
    int subjectId, {
    required String code,
    required String name,
    required int instructorId,
    String schedule = '',
  }) async {
    final response = await http.patch(
      Uri.parse(
        '$baseUrl/subjects/'
        '$subjectId/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'code': code,
        'name': name,
        'instructor': instructorId,
        'schedule': schedule,
      }),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return data;
    }

    throw Exception(_extractError(data, 'Failed to update subject.'));
  }

  static Future<void> deleteSubject(String token, int subjectId) async {
    final response = await http.delete(
      Uri.parse(
        '$baseUrl/subjects/'
        '$subjectId/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode != 204) {
      throw Exception('Failed to delete subject.');
    }
  }

  // =========================================================
  // STUDENT - ENROLL SUBJECT
  // =========================================================

  static Future<Map<String, dynamic>> enrollSubject(
    String token,
    String invitationCode,
  ) async {
    final response = await http.post(
      Uri.parse('$baseUrl/enroll-subject/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'invitation_code': invitationCode.trim().toUpperCase(),
      }),
    );

    dynamic data;

    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    if (response.statusCode == 201) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(_extractError(data, 'Failed to enroll in subject.'));
  }

  // =========================================================
  // STUDENT - MY SUBJECTS
  // =========================================================

  static Future<List<dynamic>> getMySubjects(String token) async {
    final response = await http.get(
      Uri.parse('$baseUrl/my-subjects/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }

    throw Exception(
      'Failed to load '
      'enrolled subjects.',
    );
  }

  // =========================================================
  // STUDENT - UNENROLL SUBJECT
  // =========================================================

  static Future<void> unenrollSubject(String token, int subjectId) async {
    final response = await http.delete(
      Uri.parse(
        '$baseUrl/my-subjects/'
        '$subjectId/unenroll/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode != 204) {
      dynamic data;

      try {
        data = jsonDecode(response.body);
      } catch (_) {
        data = null;
      }

      throw Exception(_extractError(data, 'Failed to unenroll.'));
    }
  }

  // =========================================================
  // OSAS - ADMISSION INTAKES
  // =========================================================

  static Future<List<dynamic>> getAdmissionIntakes(String token) async {
    final response = await http.get(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}/exams/admission-intakes/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    dynamic data;

    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    if (response.statusCode == 200) {
      return List<dynamic>.from(data);
    }

    throw Exception(_extractError(data, 'Failed to load admission intakes.'));
  }

  static Future<Map<String, dynamic>> createAdmissionIntake(
    String token, {
    required String title,
    required String schoolYear,
    String description = '',
    String? applicationStart,
    String? applicationEnd,
    required List<int> requirementIds,
    bool isPublished = false,
    bool isActive = true,
  }) async {
    final response = await http.post(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}/exams/admission-intakes/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'title': title,
        'school_year': schoolYear,
        'description': description,
        'application_start': applicationStart,
        'application_end': applicationEnd,
        'requirements': requirementIds,
        'is_published': isPublished,
        'is_active': isActive,
      }),
    );

    dynamic data;

    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    if (response.statusCode == 201) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(_extractError(data, 'Failed to create admission intake.'));
  }

  static Future<Map<String, dynamic>> updateAdmissionIntake(
    String token,
    int intakeId, {
    required String title,
    required String schoolYear,
    String description = '',
    String? applicationStart,
    String? applicationEnd,
    required List<int> requirementIds,
    required bool isPublished,
    required bool isActive,
  }) async {
    final response = await http.put(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}/exams/admission-intakes/$intakeId/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'title': title,
        'school_year': schoolYear,
        'description': description,
        'application_start': applicationStart,
        'application_end': applicationEnd,
        'requirements': requirementIds,
        'is_published': isPublished,
        'is_active': isActive,
      }),
    );

    dynamic data;

    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(_extractError(data, 'Failed to update admission intake.'));
  }

  static Future<void> deleteAdmissionIntake(String token, int intakeId) async {
    final response = await http.delete(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}/exams/admission-intakes/$intakeId/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 204) {
      return;
    }

    dynamic data;

    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    throw Exception(_extractError(data, 'Failed to delete admission intake.'));
  }

  static Future<List<dynamic>> getManagedAdmissionRequirements(
    String token,
  ) async {
    final response = await http.get(
      Uri.parse('$baseUrl/admission-requirements/manage/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    dynamic data;

    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    if (response.statusCode == 200) {
      return List<dynamic>.from(data);
    }

    throw Exception(
      _extractError(data, 'Failed to load admission requirements.'),
    );
  }

  static Future<Map<String, dynamic>> createAdmissionRequirement(
    String token, {
    required String name,
    required String description,
    required bool isRequired,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/admission-requirements/manage/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'name': name,
        'description': description,
        'is_required': isRequired,
        'is_active': true,
      }),
    );

    dynamic data;

    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    if (response.statusCode == 201) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(
      _extractError(data, 'Failed to create admission requirement.'),
    );
  }

  static Future<Map<String, dynamic>> updateAdmissionRequirement(
    String token,
    int requirementId, {
    required String name,
    required String description,
    required bool isRequired,
    required bool isActive,
  }) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/admission-requirements/manage/$requirementId/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'name': name,
        'description': description,
        'is_required': isRequired,
        'is_active': isActive,
      }),
    );

    dynamic data;

    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(
      _extractError(data, 'Failed to update admission requirement.'),
    );
  }

  static Future<void> deleteAdmissionRequirement(
    String token,
    int requirementId,
  ) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/admission-requirements/manage/$requirementId/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 204) {
      return;
    }

    dynamic data;

    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    throw Exception(
      _extractError(data, 'Failed to delete admission requirement.'),
    );
  }
  // =========================================================
  // OSAS - ADMISSION PROGRAM MASTER
  // =========================================================

  static Future<List<dynamic>> getAdmissionProgramMaster(
    String token, {
    int? departmentId,
    bool? isActive,
    bool? availableOnly,
  }) async {
    final params = <String, String>{};

    if (departmentId != null) {
      params['department'] = departmentId.toString();
    }

    if (isActive != null) {
      params['is_active'] = isActive.toString();
    }

    if (availableOnly != null) {
      params['available_only'] = availableOnly.toString();
    }

    final uri = Uri.parse(
      '${baseUrl.replaceAll('/accounts', '')}'
      '/exams/admission-program-master/',
    ).replace(
      queryParameters: params.isEmpty ? null : params,
    );

    final response = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    dynamic data;

    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    if (response.statusCode == 200) {
      return List<dynamic>.from(data);
    }

    throw Exception(
      _extractError(
        data,
        'Failed to load master program list.',
      ),
    );
  }

  // =========================================================
  // OSAS - ADMISSION PROGRAMS
  // =========================================================

  static Future<List<dynamic>> getAdmissionPrograms(
    String token, {
    int? departmentId,
    bool? isActive,
  }) async {
    final params = <String, String>{};

    if (departmentId != null) {
      params['department'] = departmentId.toString();
    }

    if (isActive != null) {
      params['is_active'] = isActive.toString();
    }

    final uri = Uri.parse(
      '${baseUrl.replaceAll('/accounts', '')}/exams/admission-programs/',
    ).replace(queryParameters: params.isEmpty ? null : params);

    final response = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    dynamic data;

    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    if (response.statusCode == 200) {
      return List<dynamic>.from(data);
    }

    throw Exception(
      _extractError(data, 'Failed to load admission programs.'),
    );
  }

  static Future<Map<String, dynamic>> createAdmissionProgram(
    String token, {
    required int masterProgramId,
    String description = '',
    bool isActive = true,
  }) async {
    final response = await http.post(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}/exams/admission-programs/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'master_program': masterProgramId,
        'description': description,
        'is_active': isActive,
      }),
    );

    dynamic data;

    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    if (response.statusCode == 201) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(
      _extractError(data, 'Failed to create admission program.'),
    );
  }

  static Future<Map<String, dynamic>> updateAdmissionProgram(
    String token,
    int programId, {
    required int masterProgramId,
    String description = '',
    required bool isActive,
  }) async {
    final response = await http.patch(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission-programs/$programId/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'master_program': masterProgramId,
        'description': description,
        'is_active': isActive,
      }),
    );

    dynamic data;

    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(
      _extractError(data, 'Failed to update admission program.'),
    );
  }

  static Future<void> deleteAdmissionProgram(
    String token,
    int programId,
  ) async {
    final response = await http.delete(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission-programs/$programId/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 204) {
      return;
    }

    dynamic data;

    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    throw Exception(
      _extractError(data, 'Failed to delete admission program.'),
    );
  }

  // =========================================================
  // OSAS - PROGRAM QUALIFICATION CRITERIA
  // =========================================================

  static Future<List<dynamic>> getAdmissionProgramCriteria(
    String token, {
    int? programId,
    int? examId,
  }) async {
    final params = <String, String>{};

    if (programId != null) {
      params['program'] = programId.toString();
    }

    if (examId != null) {
      params['exam'] = examId.toString();
    }

    final uri = Uri.parse(
      '${baseUrl.replaceAll('/accounts', '')}'
      '/exams/admission-program-criteria/',
    ).replace(queryParameters: params.isEmpty ? null : params);

    final response = await http.get(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    dynamic data;

    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    if (response.statusCode == 200) {
      return List<dynamic>.from(data);
    }

    throw Exception(
      _extractError(data, 'Failed to load qualification criteria.'),
    );
  }

  static Future<Map<String, dynamic>>
      createAdmissionProgramCriterion(
    String token, {
    required int programId,
    required int sectionId,
    required double minimumPercentage,
    bool isRequired = true,
  }) async {
    final response = await http.post(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission-program-criteria/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'program': programId,
        'section': sectionId,
        'minimum_percentage': minimumPercentage,
        'is_required': isRequired,
      }),
    );

    dynamic data;

    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    if (response.statusCode == 201) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(
      _extractError(data, 'Failed to create qualification criterion.'),
    );
  }

  static Future<Map<String, dynamic>>
      updateAdmissionProgramCriterion(
    String token,
    int criterionId, {
    required int programId,
    required int sectionId,
    required double minimumPercentage,
    required bool isRequired,
  }) async {
    final response = await http.patch(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission-program-criteria/$criterionId/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'program': programId,
        'section': sectionId,
        'minimum_percentage': minimumPercentage,
        'is_required': isRequired,
      }),
    );

    dynamic data;

    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(
      _extractError(data, 'Failed to update qualification criterion.'),
    );
  }

  static Future<void> deleteAdmissionProgramCriterion(
    String token,
    int criterionId,
  ) async {
    final response = await http.delete(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission-program-criteria/$criterionId/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 204) {
      return;
    }

    dynamic data;

    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    throw Exception(
      _extractError(data, 'Failed to delete qualification criterion.'),
    );
  }

  // =========================================================
  // ADMISSION EXAMS
  // =========================================================

  static Future<List<dynamic>> getAdmissionExams(String token) async {
    final response = await http.get(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }

    throw Exception(
      'Failed to load exams: '
      '${response.body}',
    );
  }

  static Future<Map<String, dynamic>> createAdmissionExam(
    String token,
    String title,
    String description,
    int qualifyingScore, {
    required int intakeId,
  }) async {
    final response = await http.post(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'intake': intakeId,
        'title': title,
        'description': description,
        'qualifying_score': qualifyingScore,
      }),
    );

    if (response.statusCode == 201) {
      return jsonDecode(response.body);
    }

    throw Exception(
      'Failed to create exam: '
      '${response.body}',
    );
  }

  static Future<List<int>> generateAdmissionQuestionnaire(
    String token, {
    required int examId,
    required int copies,
  }) async {
    final response = await http.post(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission/$examId/questionnaire/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'copies': copies,
      }),
    );

    if (response.statusCode == 200) {
      return response.bodyBytes;
    }

    dynamic data;

    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    throw Exception(
      data is Map && data['error'] != null
          ? data['error'].toString()
          : 'Failed to generate questionnaire.',
    );
  }

  static Future<List<int>> generateAdmissionPaper(
    String token, {
    required int examId,
    required int applicantId,
    required String header,
    required String paperTitle,
    required String subtitle,
    required String instructions,
  }) async {
    final response = await http.post(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission/$examId/paper/$applicantId/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'header': header,
        'paper_title': paperTitle,
        'subtitle': subtitle,
        'instructions': instructions,
      }),
    );

    if (response.statusCode == 200) {
      return response.bodyBytes;
    }

    throw Exception('Failed to generate exam paper.');
  }

  static Future<List<int>> generateAdmissionBatchPaper(
    String token, {
    required int examId,
    required int scheduleId,
    required int copies,
  }) async {
    final response = await http.post(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission/$examId/schedules/$scheduleId/generate-paper/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'copies': copies,
      }),
    );

    if (response.statusCode == 200) {
      return response.bodyBytes;
    }

    dynamic data;

    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    throw Exception(
      data is Map && data['error'] != null
          ? data['error'].toString()
          : 'Failed to generate OMR answer sheets.',
    );
  }

  // =========================================================
  // ADMISSION EXAM SECTIONS
  // =========================================================

  static Future<List<dynamic>> getAdmissionExamSections(
    String token,
    int examId,
  ) async {
    final response = await http.get(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission/$examId/sections/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }

    throw Exception(
      'Failed to load exam sections: '
      '${response.body}',
    );
  }

  static Future<Map<String, dynamic>> createAdmissionExamSection(
    String token, {
    required int examId,
    required String title,
    required String instructions,
    required int order,
  }) async {
    final response = await http.post(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission/$examId/sections/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'title': title,
        'instructions': instructions,
        'order': order,
      }),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 201) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(_extractError(data, 'Failed to create exam section.'));
  }

  static Future<Map<String, dynamic>> updateAdmissionExamSection(
    String token, {
    required int sectionId,
    required String title,
    required String instructions,
    required int order,
  }) async {
    final response = await http.patch(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission/sections/$sectionId/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'title': title,
        'instructions': instructions,
        'order': order,
      }),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(_extractError(data, 'Failed to update exam section.'));
  }

  static Future<void> deleteAdmissionExamSection(
    String token,
    int sectionId,
  ) async {
    final response = await http.delete(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission/sections/$sectionId/',
      ),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode != 204) {
      throw Exception(
        'Failed to delete exam section: '
        '${response.body}',
      );
    }
  }

  static Future<Map<String, dynamic>> assignQuestionsToAdmissionSection(
    String token, {
    required int sectionId,
    required int startItem,
    required int endItem,
  }) async {
    final response = await http.post(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission/sections/'
        '$sectionId/assign-questions/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'start_item': startItem, 'end_item': endItem}),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(_extractError(data, 'Failed to assign questions.'));
  }
  // =========================================================
  // ADMISSION ANSWER KEY
  // =========================================================

  static Future<Map<String, dynamic>> previewAdmissionAnswerKey(
    String token,
    int examId,
    List<int> fileBytes,
    String fileName,
  ) async {
    return _uploadAdmissionAnswerKey(
      token,
      examId,
      fileBytes,
      fileName,
      commit: false,
    );
  }

  static Future<Map<String, dynamic>> saveAdmissionAnswerKey(
    String token,
    int examId,
    List<int> fileBytes,
    String fileName,
  ) async {
    return _uploadAdmissionAnswerKey(
      token,
      examId,
      fileBytes,
      fileName,
      commit: true,
    );
  }

  static Future<Map<String, dynamic>> _uploadAdmissionAnswerKey(
    String token,
    int examId,
    List<int> fileBytes,
    String fileName, {
    required bool commit,
  }) async {
    final uri = Uri.parse(
      '${baseUrl.replaceAll('/accounts', '')}'
      '/exams/admission/$examId/answer-key/upload/',
    );

    final request = http.MultipartRequest('POST', uri);
    request.headers['Authorization'] = 'Bearer $token';
    request.fields['commit'] = commit ? 'true' : 'false';
    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        fileBytes,
        filename: fileName,
      ),
    );

    final streamed = await request.send();
    final body = await streamed.stream.bytesToString();

    Map<String, dynamic> data = {};
    if (body.trim().isNotEmpty) {
      final decoded = jsonDecode(body);
      if (decoded is Map) {
        data = Map<String, dynamic>.from(decoded);
      }
    }

    final success = commit
        ? streamed.statusCode == 201
        : streamed.statusCode == 200;

    if (success) {
      return data;
    }

    throw Exception(
      _extractError(
        data,
        commit
            ? 'Failed to save admission answer key.'
            : 'Failed to preview admission answer key.',
      ),
    );
  }

  static Future<Map<String, dynamic>> getAdmissionAnswerKey(
    String token,
    int examId,
  ) async {
    final response = await http.get(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission/$examId/answer-key/',
      ),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data is Map) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(
      _extractError(data, 'Failed to load admission answer key.'),
    );
  }

  static Future<void> clearAdmissionAnswerKey(
    String token,
    int examId,
  ) async {
    final response = await http.delete(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission/$examId/answer-key/',
      ),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode != 204) {
      Map<String, dynamic> data = {};
      if (response.body.trim().isNotEmpty) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map) {
          data = Map<String, dynamic>.from(decoded);
        }
      }

      throw Exception(
        _extractError(data, 'Failed to clear admission answer key.'),
      );
    }
  }

  // =========================================================
  // QUESTIONS
  // =========================================================

  static Future<void> uploadQuestions(
    String token,
    int examId,
    List<int> fileBytes,
    String fileName,
  ) async {
    final uri = Uri.parse(
      '${baseUrl.replaceAll('/accounts', '')}'
      '/exams/admission/'
      '$examId/upload-questions/',
    );

    final request = http.MultipartRequest('POST', uri);

    request.headers['Authorization'] = 'Bearer $token';

    request.files.add(
      http.MultipartFile.fromBytes('file', fileBytes, filename: fileName),
    );

    final response = await request.send();

    if (response.statusCode != 201) {
      throw Exception('Failed to upload questions');
    }
  }

  static Future<List<dynamic>> getQuestions(String token, int examId) async {
    final response = await http.get(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission/'
        '$examId/questions/',
      ),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }

    throw Exception('Failed to load questions');
  }

  static Future<Map<String, dynamic>> createQuestion(
    String token, {
    required int examId,
    required String questionText,
    required String choiceA,
    required String choiceB,
    required String choiceC,
    required String choiceD,
    required String correctAnswer,
    required int order,
  }) async {
    final response = await http.post(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/questions/create/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'exam': examId,
        'question_text': questionText,
        'choice_a': choiceA,
        'choice_b': choiceB,
        'choice_c': choiceC,
        'choice_d': choiceD,
        'correct_answer': correctAnswer,
        'order': order,
      }),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 201) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(_extractError(data, 'Failed to create question.'));
  }

  static Future<void> updateQuestion(
    String token,
    int questionId,
    Map<String, dynamic> data,
  ) async {
    final response = await http.patch(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/questions/'
        '$questionId/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(data),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to update question');
    }
  }

  // =========================================================
  // EXAM UPDATE
  // =========================================================

  static Future<void> updateExam(
    String token,
    int examId,
    Map<String, dynamic> data,
  ) async {
    final response = await http.patch(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission/'
        '$examId/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode(data),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to update exam');
    }
  }

  static Future<void> deleteExam(String token, int examId) async {
    final response = await http.delete(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission/'
        '$examId/',
      ),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode != 204) {
      throw Exception('Failed to delete exam');
    }
  }

  // =========================================================
  // ADMISSION RESULTS
  // =========================================================

  static Future<List<dynamic>> getAdmissionResults(String token) async {
    final response = await http.get(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission-results/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }

    throw Exception(
      'Failed to load applicant '
      'results: ${response.body}',
    );
  }

  static Future<Map<String, dynamic>> getAdmissionResultDetail(
    String token,
    int resultId,
  ) async {
    final response = await http.get(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission-results/'
        '$resultId/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(jsonDecode(response.body));
    }

    throw Exception(
      'Failed to load admission result details: '
      '${response.body}',
    );
  }


  // =========================================================
  // SCHOOL / INSTITUTION BRANDING
  // =========================================================

  static Future<Map<String, dynamic>> getSchoolBranding(
    String token,
  ) async {
    final response = await http.get(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/school-branding/',
      ),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );

    dynamic data;
    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(data as Map);
    }

    throw Exception(
      _extractError(data, 'Failed to load school branding.'),
    );
  }

  static Future<Map<String, dynamic>> updateSchoolBranding(
    String token, {
    required String schoolName,
    required String campusName,
    required String academicYear,
    required String accentColor,
    required String footerText,
    List<int>? logoBytes,
    String? logoFileName,
    bool removeLogo = false,
  }) async {
    final uri = Uri.parse(
      '${baseUrl.replaceAll('/accounts', '')}'
      '/exams/school-branding/',
    );

    final request = http.MultipartRequest('PATCH', uri);
    request.headers['Authorization'] = 'Bearer $token';

    request.fields.addAll({
      'school_name': schoolName,
      'campus_name': campusName,
      'academic_year': academicYear,
      'accent_color': accentColor,
      'footer_text': footerText,
      'remove_logo': removeLogo ? 'true' : 'false',
    });

    if (logoBytes != null && logoBytes.isNotEmpty) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'logo',
          logoBytes,
          filename: logoFileName ?? 'school_logo.png',
        ),
      );
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    dynamic data;
    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(data as Map);
    }

    throw Exception(
      _extractError(data, 'Failed to update school branding.'),
    );
  }

  // =========================================================
  // PROFILE
  // =========================================================

  static Future<Map<String, dynamic>> getProfile(String token) async {
    final response = await http.get(
      Uri.parse('$baseUrl/profile/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }

    throw Exception(
      'Failed to load profile: '
      '${response.body}',
    );
  }

  static Future<Uint8List?> getProfilePhoto(String token) async {
    final response = await http.get(
      Uri.parse('$baseUrl/profile/photo/'),
      headers: {'Authorization': 'Bearer $token'},
    ).timeout(const Duration(seconds: 30));
    if (response.statusCode == 404) return null;
    if (response.statusCode == 200) return response.bodyBytes;
    throw Exception('Unable to load your profile photo.');
  }

  static Future<Uint8List?> getUserProfilePhoto(String token, int userId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/users/$userId/photo/'),
      headers: {'Authorization': 'Bearer $token'},
    ).timeout(const Duration(seconds: 30));
    if (response.statusCode == 404) return null;
    if (response.statusCode == 200) return response.bodyBytes;
    throw Exception('Unable to load this profile photo.');
  }

  static Future<Map<String, dynamic>> uploadProfilePhoto(
    String token,
    Uint8List bytes,
    String filename,
  ) async {
    final request = http.MultipartRequest(
      'POST', Uri.parse('$baseUrl/profile/photo/'),
    );
    request.headers['Authorization'] = 'Bearer $token';
    request.files.add(http.MultipartFile.fromBytes(
      'photo', bytes, filename: filename,
    ));
    final stream = await request.send().timeout(const Duration(seconds: 30));
    final response = await http.Response.fromStream(stream)
        .timeout(const Duration(seconds: 30));
    dynamic data;
    try {
      data = jsonDecode(response.body);
    } catch (_) {
      throw Exception('The server returned an invalid response. Please try again.');
    }
    if (response.statusCode == 200) {
      final result = Map<String, dynamic>.from(data as Map);
      profilePhotoChanges.value++;
      return result;
    }
    if (response.statusCode == 429) {
      throw Exception('Too many photo uploads. Please wait before trying again.');
    }
    throw Exception(_extractError(data, 'Unable to save your profile photo.'));
  }

  static Future<void> changePassword(
    String token,
    String currentPassword,
    String newPassword,
  ) async {
    final response = await http.post(
      Uri.parse('$baseUrl/change-password/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'current_password': currentPassword,
        'new_password': newPassword,
      }),
    );

    if (response.statusCode != 200) {
      final body = jsonDecode(response.body);

      throw Exception(
        body['error'] ??
            'Failed to '
                'change password',
      );
    }
  }

  /// Saves the recovery address without requesting a password reset.
  static Future<Map<String, dynamic>> updateRecoveryEmail(
    String token,
    String recoveryEmail,
  ) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/profile/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'recovery_email': recoveryEmail.trim(),
      }),
    ).timeout(const Duration(seconds: 30));

    dynamic data;
    try {
      data = jsonDecode(response.body);
    } catch (_) {
      throw Exception('The server returned an invalid response. Please try again.');
    }

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(data as Map);
    }
    if (response.statusCode == 429) {
      throw Exception('Too many recovery-email requests. Please wait before trying again.');
    }

    throw Exception(_extractError(data, 'Failed to save recovery email.'));
  }

  // Preserve the old method signature for callers, while writing only the
  // separate recovery field. The login/account email is never updated here.
  static Future<Map<String, dynamic>> updatePersonalEmail(
    String token,
    String email,
  ) async {
    final result = await updateRecoveryEmail(token, email);
    return Map<String, dynamic>.from(result['user'] as Map);
  }

  static Future<Map<String, dynamic>> updateProfile(
    String token,
    String username,
    String email, {
    String? firstName,
    String? lastName,
  }) async {
    // Do not reinterpret a legacy caller's login email as a recovery email.
    throw Exception('Account identity is read-only. Use the Recovery Email section instead.');
  }

  // =========================================================
  // APPLICANT - ADMISSION REQUIREMENTS
  // =========================================================
  static Future<List<dynamic>> getApplicantAdmissionIntakes(
    String token,
  ) async {
    final response = await http.get(
      Uri.parse('$baseUrl/admission-intakes/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    dynamic data;

    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    if (response.statusCode == 200) {
      return List<dynamic>.from(data);
    }

    throw Exception(
      _extractError(data, 'Failed to load admission applications.'),
    );
  }

  static Future<Map<String, dynamic>> applyToAdmissionIntake(
    String token,
    int intakeId,
    int programId,
  ) async {
    final response = await http.post(
      Uri.parse('$baseUrl/admission-intakes/$intakeId/apply/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'program': programId,
      }),
    );

    dynamic data;

    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    if (response.statusCode == 200 || response.statusCode == 201) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(_extractError(data, 'Failed to apply for admission.'));
  }

  static Future<List<dynamic>> getAdmissionRequirements(
    String token,
    int intakeId,
  ) async {
    final response = await http.get(
      Uri.parse(
        '$baseUrl/admission-requirements/'
        '?intake_id=$intakeId',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    dynamic data;

    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    if (response.statusCode == 200) {
      return List<dynamic>.from(data);
    }

    throw Exception(
      _extractError(data, 'Failed to load admission requirements.'),
    );
  }

  static Future<Map<String, dynamic>?> getMyApplicantApplication(
    String token,
    int intakeId,
  ) async {
    final response = await http.get(
      Uri.parse(
        '$baseUrl/applicant/application/'
        '?intake_id=$intakeId',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    dynamic data;

    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    if (response.statusCode == 200) {
      if (data == null) {
        return null;
      }

      if (data is Map<String, dynamic>) {
        if (data.containsKey('application') && data['application'] == null) {
          return null;
        }

        if (data.containsKey('application') && data['application'] is Map) {
          return Map<String, dynamic>.from(data['application']);
        }

        return data;
      }

      return null;
    }

    throw Exception(
      _extractError(data, 'Failed to load applicant application.'),
    );
  }

  static Future<Map<String, dynamic>> uploadAdmissionRequirement(
    String token, {
    required int intakeId,
    required int requirementId,
    required List<int> fileBytes,
    required String fileName,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/applicant/requirements/upload/'),
    );

    request.headers['Authorization'] = 'Bearer $token';

    request.fields['intake_id'] = intakeId.toString();
    request.fields['requirement'] = requirementId.toString();

    request.files.add(
      http.MultipartFile.fromBytes('file', fileBytes, filename: fileName),
    );

    final streamedResponse = await request.send();

    final response = await http.Response.fromStream(streamedResponse);

    dynamic data;

    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    if (response.statusCode == 200 || response.statusCode == 201) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(
      _extractError(data, 'Failed to upload admission requirement.'),
    );
  }

  static Future<Map<String, dynamic>> submitAdmissionRequirements(
    String token,
    int intakeId,
  ) async {
    final response = await http.post(
      Uri.parse('$baseUrl/applicant/requirements/submit/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'intake_id': intakeId}),
    );

    dynamic data;

    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    if (response.statusCode == 200 || response.statusCode == 201) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(
      _extractError(data, 'Failed to submit admission requirements.'),
    );
  }

  // =========================================================
  // OSAS - APPLICANT VERIFICATION
  // =========================================================

  static Future<List<dynamic>> getApplicantVerificationList(
    String token,
  ) async {
    final response = await http.get(
      Uri.parse('$baseUrl/applicant-verification/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    dynamic data;

    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    if (response.statusCode == 200) {
      return List<dynamic>.from(data);
    }

    throw Exception(
      _extractError(data, 'Failed to load applicant verification list.'),
    );
  }

  static Future<Map<String, dynamic>> reviewApplicantRequirement(
    String token, {
    required int submissionId,
    required String reviewStatus,
    String remarks = '',
  }) async {
    final response = await http.patch(
      Uri.parse(
        '$baseUrl/applicant-verification/'
        'requirements/$submissionId/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'review_status': reviewStatus, 'remarks': remarks}),
    );

    dynamic data;

    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(_extractError(data, 'Failed to review requirement.'));
  }

  static Future<Map<String, dynamic>> verifyApplicantApplication(
    String token, {
    required int applicationId,
    String remarks = '',
  }) async {
    final response = await http.patch(
      Uri.parse(
        '$baseUrl/applicant-verification/'
        '$applicationId/verify/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'remarks': remarks}),
    );

    dynamic data;

    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(_extractError(data, 'Failed to verify applicant.'));
  }

  static Future<Map<String, dynamic>> markApplicantIncomplete(
    String token, {
    required int applicationId,
    required String remarks,
  }) async {
    final response = await http.patch(
      Uri.parse(
        '$baseUrl/applicant-verification/'
        '$applicationId/incomplete/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'remarks': remarks}),
    );

    dynamic data;

    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(
      _extractError(data, 'Failed to mark applicant as incomplete.'),
    );
  }

  // =========================================================
  // ERROR HELPER
  // =========================================================

  static String _extractError(dynamic data, String fallback) {
    if (data is Map<String, dynamic>) {
      if (data['error'] != null) {
        return data['error'].toString();
      }

      if (data['detail'] != null) {
        return data['detail'].toString();
      }

      for (final value in data.values) {
        if (value is List && value.isNotEmpty) {
          return value.first.toString();
        }

        if (value is String) {
          return value;
        }
      }
    }

    return fallback;
  }

  static Future<void> deleteQuestion(String token, int questionId) async {
    final response = await http.delete(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/questions/$questionId/',
      ),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode != 204) {
      throw Exception('Failed to delete question.');
    }
  }
  // =========================================================
  // ADMISSION EXAM SCHEDULES / BATCHES
  // =========================================================

  static Future<List<dynamic>> getExamSchedules(
    String token,
    int examId,
  ) async {
    final response = await http.get(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission/$examId/schedules/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }

    throw Exception('Failed to load exam schedules: ${response.body}');
  }

  static Future<Map<String, dynamic>> createExamSchedule(
    String token, {
    required int examId,
    required String scheduleDate,
    required String startTime,
    required String endTime,
    required int capacity,
    String? bookingDeadline,
  }) async {
    final response = await http.post(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission/$examId/schedules/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'exam': examId,
        'schedule_date': scheduleDate,
        'start_time': startTime,
        'end_time': endTime,
        'capacity': capacity,
        'is_active': true,
        'booking_deadline': bookingDeadline,
      }),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 201) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception('Failed to create schedule: $data');
  }

  static Future<Map<String, dynamic>> updateExamSchedule(
    String token, {
    required int scheduleId,
    required String scheduleDate,
    required String startTime,
    required String endTime,
    required int capacity,
    required bool isActive,
    String? bookingDeadline,
  }) async {
    final response = await http.patch(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission/schedules/$scheduleId/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'schedule_date': scheduleDate,
        'start_time': startTime,
        'end_time': endTime,
        'capacity': capacity,
        'is_active': isActive,
        'booking_deadline': bookingDeadline,
      }),
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception('Failed to update schedule: $data');
  }

  static Future<void> deleteExamSchedule(String token, int scheduleId) async {
    final response = await http.delete(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission/schedules/$scheduleId/',
      ),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode != 204) {
      throw Exception('Failed to delete schedule: ${response.body}');
    }
  }

  // =========================================================
  // ADMISSION EXAM BOOKINGS
  // =========================================================

  static Future<List<dynamic>> getScheduleBookings(
    String token,
    int scheduleId,
  ) async {
    final response = await http.get(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission/schedules/$scheduleId/bookings/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }

    throw Exception('Failed to load schedule bookings: ${response.body}');
  }

  static Future<Map<String, dynamic>> bookExamSchedule(
    String token,
    int scheduleId,
  ) async {
    final response = await http.post(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission/schedules/$scheduleId/book/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    dynamic data;

    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = {'error': response.body};
    }

    if (response.statusCode == 200 || response.statusCode == 201) {
      return Map<String, dynamic>.from(data);
    }

    final message = data is Map && data['error'] != null
        ? data['error'].toString()
        : 'Failed to book exam schedule.';

    throw Exception(message);
  }

  static Future<Map<String, dynamic>?> getMyAdmissionBooking(
    String token,
  ) async {
    final response = await http.get(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission/my-booking/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      if (data['booking'] == null) {
        return null;
      }

      return Map<String, dynamic>.from(data['booking']);
    }

    throw Exception(
      'Failed to load selected schedule: '
      '${response.body}',
    );
  }

  static Future<List<dynamic>> getMyAdmissionResults(String token) async {
    final response = await http.get(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/applicant/admission-results/',
      ),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      return List<dynamic>.from(jsonDecode(response.body));
    }

    throw Exception('Failed to load applicant admission results.');
  }

  static Future<Map<String, dynamic>> getAdmissionItemAnalysis(
    String token,
    int examId,
  ) async {
    final response = await http.get(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission/'
        '$examId/item-analysis/',
      ),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(jsonDecode(response.body));
    }

    throw Exception('Failed to load admission item analysis');
  }

  // =========================================================
  // ADMISSION OMR SCANNER
  // =========================================================

  static Future<Map<String, dynamic>> getAdmissionScannerContext(
    String token, {
    required int examId,
    required int scheduleId,
  }) async {
    final response = await http.get(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission/$examId/schedules/$scheduleId/scanner-context/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    dynamic data;
    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = {'error': response.body};
    }

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(
      data is Map && data['error'] != null
          ? data['error'].toString()
          : 'Failed to load scanner context.',
    );
  }

  static Future<Map<String, dynamic>> scanAdmissionOmrPage(
    String token, {
    required int examId,
    required int scheduleId,
    required List<int> imageBytes,
    required String filename,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission/$examId/schedules/$scheduleId/scan-omr/',
      ),
    );

    request.headers['Authorization'] = 'Bearer $token';
    request.files.add(
      http.MultipartFile.fromBytes(
        'image',
        imageBytes,
        filename: filename,
      ),
    );

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    dynamic data;
    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = {'error': response.body};
    }

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(
      data is Map && data['error'] != null
          ? data['error'].toString()
          : 'Failed to scan OMR sheet.',
    );
  }

  static Future<Map<String, dynamic>> scanAdmissionStandardizedOmrPage(
    String token, {
    required int examId,
    required int scheduleId,
    required int applicantId,
    required int pageNumber,
    required List<int> imageBytes,
    required String filename,
    String templateCode = 'DAT_L2_FORM_C',
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission/$examId/schedules/$scheduleId/'
        'scan-standardized-omr/',
      ),
    );

    request.headers['Authorization'] = 'Bearer $token';
    request.fields['applicant'] = applicantId.toString();
    request.fields['page_number'] = pageNumber.toString();
    request.fields['template_code'] = templateCode;

    request.files.add(
      http.MultipartFile.fromBytes(
        'image',
        imageBytes,
        filename: filename,
      ),
    );

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    dynamic data;
    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = {'error': response.body};
    }

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(
      data is Map && data['error'] != null
          ? data['error'].toString()
          : 'Failed to scan standardized answer sheet.',
    );
  }

  static Future<Map<String, dynamic>> processAdmissionScannerResult(
    String token, {
    required int examId,
    required int scheduleId,
    required int applicantId,
    required List<Map<String, dynamic>> answers,
  }) async {
    final response = await http.post(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission/$examId/process-result/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'applicant': applicantId,
        'schedule': scheduleId,
        'answers': answers,
      }),
    );

    dynamic data;
    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = {'error': response.body};
    }

    if (response.statusCode == 200 || response.statusCode == 201) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(
      data is Map && data['error'] != null
          ? data['error'].toString()
          : 'Failed to save scanned admission result.',
    );
  }


  // =========================================================
  // STANDARDIZED ADMISSION SCORING
  // =========================================================

  static Future<Map<String, dynamic>> previewStandardizedAdmissionScore(
    String token, {
    required int examId,
    required int scheduleId,
    required int applicantId,
    required List<Map<String, dynamic>> pages,
  }) async {
    final response = await http.post(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission/$examId/standardized-score/preview/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'schedule': scheduleId,
        'applicant': applicantId,
        'pages': pages,
      }),
    );

    dynamic data;
    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = {'error': response.body};
    }

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(
      data is Map && data['error'] != null
          ? data['error'].toString()
          : 'Failed to calculate standardized admission score.',
    );
  }

  static Future<Map<String, dynamic>> saveStandardizedAdmissionResult(
    String token, {
    required int examId,
    required int scheduleId,
    required int applicantId,
    required List<Map<String, dynamic>> pages,
    required List<Map<String, dynamic>> metrics,
  }) async {
    final response = await http.post(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/admission/$examId/standardized-score/save/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'schedule': scheduleId,
        'applicant': applicantId,
        'pages': pages,
        'metrics': metrics,
      }),
    );

    dynamic data;
    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = {'error': response.body};
    }

    if (response.statusCode == 200 || response.statusCode == 201) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(
      data is Map && data['error'] != null
          ? data['error'].toString()
          : 'Failed to save standardized admission result.',
    );
  }

  // =========================================================
  // DEPARTMENT HEAD - PROGRAM REQUIRED STANINE
  // =========================================================

  static Future<List<dynamic>> getDepartmentProgramStanines(
    String token,
  ) async {
    final response = await http.get(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/department/program-stanines/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    dynamic data;
    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    if (response.statusCode == 200) {
      return List<dynamic>.from(data);
    }

    throw Exception(
      _extractError(data, 'Failed to load program stanine requirements.'),
    );
  }

  static Future<Map<String, dynamic>> updateDepartmentProgramRequiredStanine(
    String token, {
    required int programId,
    int? requiredStanine,
    required List<String> requiredSections,
  }) async {
    final response = await http.patch(
      Uri.parse(
        '${baseUrl.replaceAll('/accounts', '')}'
        '/exams/department/program-stanines/$programId/',
      ),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'required_stanine': requiredStanine,
        'required_sections': requiredSections,
      }),
    );

    dynamic data;
    try {
      data = jsonDecode(response.body);
    } catch (_) {
      data = null;
    }

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(data);
    }

    throw Exception(
      _extractError(data, 'Failed to update required stanine.'),
    );
  }

}
