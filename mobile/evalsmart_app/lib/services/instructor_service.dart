import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'package:evalsmart_app/config/api.dart';

class InstructorService {
  static String get baseUrl => ApiConfig.baseUrl.replaceAll('/accounts', '');

  // =========================================================
  // HEADERS
  // =========================================================

  static Map<String, String> _headers(String token) {
    return {
      'Content-Type': 'application/json',

      'Authorization': 'Bearer $token',
    };
  }

  // =========================================================
  // ERROR MESSAGE
  // =========================================================

  static String _getErrorMessage(http.Response response, String fallback) {
    try {
      final decoded = jsonDecode(response.body);

      if (decoded is Map) {
        if (decoded['error'] != null) {
          return decoded['error'].toString();
        }

        if (decoded['detail'] != null) {
          return decoded['detail'].toString();
        }

        for (final entry in decoded.entries) {
          final value = entry.value;

          if (value is List && value.isNotEmpty) {
            return value.first.toString();
          }

          if (value != null) {
            return value.toString();
          }
        }
      }
    } catch (_) {}

    return fallback;
  }

  // =========================================================
  // DECODE LIST
  // =========================================================

  static List<Map<String, dynamic>> _decodeList(http.Response response) {
    final decoded = jsonDecode(response.body);

    if (decoded is List) {
      return decoded
          .map<Map<String, dynamic>>((item) => Map<String, dynamic>.from(item))
          .toList();
    }

    if (decoded is Map && decoded['results'] is List) {
      return (decoded['results'] as List)
          .map<Map<String, dynamic>>((item) => Map<String, dynamic>.from(item))
          .toList();
    }

    return [];
  }

  // =========================================================
  // =========================================================
  // SUBJECTS
  // =========================================================
  // =========================================================

  // =========================================================
  // MY SUBJECTS
  // =========================================================

  static Future<List<Map<String, dynamic>>> getMySubjects({
    required String token,
  }) async {
    final response = await http.get(
      Uri.parse(
        '$baseUrl/subjects/'
        'instructor/'
        'my-subjects/',
      ),
      headers: _headers(token),
    );

    if (response.statusCode == 200) {
      return _decodeList(response);
    }

    throw Exception(
      _getErrorMessage(
        response,
        'Failed to load '
        'subjects.',
      ),
    );
  }

  // =========================================================
  // CREATE OWN SUBJECT
  // =========================================================

  static Future<Map<String, dynamic>> createSubject({
    required String token,
    required String code,
    required String name,
    required List<String> scheduleDays,
    required String scheduleStartTime,
    required String scheduleEndTime,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/subjects/'),
      headers: _headers(token),
      body: jsonEncode({
        'code': code.trim().toUpperCase(),
        'name': name.trim(),
        'schedule_days': scheduleDays,
        'schedule_start_time': scheduleStartTime,
        'schedule_end_time': scheduleEndTime,
      }),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return Map<String, dynamic>.from(jsonDecode(response.body));
    }

    throw Exception(_getErrorMessage(response, 'Failed to create subject.'));
  }

  // =========================================================
  // GENERATE / REGENERATE INVITATION CODE
  // =========================================================

  static Future<Map<String, dynamic>> generateCode({
    required String token,
    required int subjectId,
  }) async {
    final response = await http.post(
      Uri.parse(
        '$baseUrl/subjects/'
        'instructor/'
        '$subjectId/'
        'generate-code/',
      ),
      headers: _headers(token),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return Map<String, dynamic>.from(jsonDecode(response.body));
    }

    throw Exception(
      _getErrorMessage(
        response,
        'Failed to generate '
        'invitation code.',
      ),
    );
  }

  // =========================================================
  // AVAILABLE STUDENTS
  // =========================================================

  static Future<List<Map<String, dynamic>>> getAvailableStudents({
    required String token,
    required int subjectId,
  }) async {
    final response = await http.get(
      Uri.parse(
        '$baseUrl/subjects/'
        'instructor/'
        '$subjectId/'
        'available-students/',
      ),
      headers: _headers(token),
    );

    if (response.statusCode == 200) {
      return _decodeList(response);
    }

    throw Exception(
      _getErrorMessage(
        response,
        'Failed to load '
        'available students.',
      ),
    );
  }

  // =========================================================
  // INVITE STUDENTS
  // =========================================================

  static Future<Map<String, dynamic>> inviteStudents({
    required String token,
    required int subjectId,
    required List<int> studentIds,
  }) async {
    final response = await http.post(
      Uri.parse(
        '$baseUrl/subjects/'
        'instructor/'
        '$subjectId/'
        'invite-students/',
      ),
      headers: _headers(token),
      body: jsonEncode({'student_ids': studentIds}),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return Map<String, dynamic>.from(jsonDecode(response.body));
    }

    throw Exception(
      _getErrorMessage(
        response,
        'Failed to invite '
        'students.',
      ),
    );
  }

  // =========================================================
  // ENROLLED STUDENTS
  // =========================================================

  static Future<List<Map<String, dynamic>>> getEnrolledStudents({
    required String token,
    required int subjectId,
  }) async {
    final response = await http.get(
      Uri.parse(
        '$baseUrl/subjects/'
        'instructor/'
        '$subjectId/'
        'enrolled-students/',
      ),
      headers: _headers(token),
    );

    if (response.statusCode == 200) {
      return _decodeList(response);
    }

    throw Exception(
      _getErrorMessage(
        response,
        'Failed to load '
        'enrolled students.',
      ),
    );
  }

  // =========================================================
  // =========================================================
  // ACADEMIC TESTS
  // =========================================================
  // =========================================================
  static Future<List<dynamic>> getAcademicTestSections({
    required String token,
    required int testId,
  }) async {
    final response = await http.get(
      Uri.parse('$baseUrl/exams/academic/tests/$testId/sections/'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }

    throw Exception(
      _getErrorMessage(response, 'Failed to load test sections.'),
    );
  }

  static Future<Map<String, dynamic>> createAcademicTestSection({
    required String token,
    required int testId,
    required String title,
    required String instructions,
    required int startItem,
    required int endItem,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/exams/academic/tests/$testId/sections/'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'title': title,
        'instructions': instructions,
        'order': startItem,
        'start_item': startItem,
        'end_item': endItem,
      }),
    );

    if (response.statusCode == 201) {
      return jsonDecode(response.body);
    }

    throw Exception(_getErrorMessage(response, 'Failed to create section.'));
  }

  static Future<Map<String, dynamic>> updateAcademicTestSection({
    required String token,
    required int sectionId,
    required String title,
    required String instructions,
    required int startItem,
    required int endItem,
  }) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/exams/academic/sections/$sectionId/'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'title': title,
        'instructions': instructions,
        'order': startItem,
        'start_item': startItem,
        'end_item': endItem,
      }),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }

    throw Exception(_getErrorMessage(response, 'Failed to update section.'));
  }

  static Future<void> deleteAcademicTestSection({
    required String token,
    required int sectionId,
  }) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/exams/academic/sections/$sectionId/'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 204) {
      return;
    }

    throw Exception(_getErrorMessage(response, 'Failed to delete section.'));
  }

  static Future<Map<String, dynamic>> assignQuestionsToAcademicSection({
    required String token,
    required int sectionId,
    required int startItem,
    required int endItem,
  }) async {
    final response = await http.post(
      Uri.parse(
        '$baseUrl/exams/academic/sections/'
        '$sectionId/assign-questions/',
      ),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'start_item': startItem, 'end_item': endItem}),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }

    throw Exception(_getErrorMessage(response, 'Failed to assign questions.'));
  }

  // =========================================================
  // QUESTION BANK
  // =========================================================

  static Future<List<Map<String, dynamic>>> getQuestionBank({
    required String token,
    required int subjectId,
  }) async {
    final response = await http.get(
      Uri.parse('$baseUrl/exams/academic/subjects/$subjectId/question-bank/'),
      headers: _headers(token),
    );

    if (response.statusCode == 200) {
      return _decodeList(response);
    }

    throw Exception(
      _getErrorMessage(response, 'Failed to load the Question Bank.'),
    );
  }

  static Future<Map<String, dynamic>> importQuestionBankTxt({
    required String token,
    required int subjectId,
    required Uint8List bytes,
    required String filename,
    required String usageType,
    required String difficulty,
    String topic = '',
    String sourceReference = '',
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/exams/academic/subjects/$subjectId/question-bank/import/'),
    );
    request.headers['Authorization'] = 'Bearer $token';
    request.fields.addAll({
      'usage_type': usageType,
      'difficulty': difficulty,
      'topic': topic,
      'source_reference': sourceReference,
    });
    request.files.add(
      http.MultipartFile.fromBytes('file', bytes, filename: filename),
    );
    final response = await http.Response.fromStream(await request.send());
    if (response.statusCode == 200 || response.statusCode == 201) {
      return Map<String, dynamic>.from(jsonDecode(response.body) as Map);
    }
    throw Exception(_getErrorMessage(response, 'Could not import the TXT file.'));
  }

  static Future<Map<String, dynamic>> createQuestionBankItem({
    required String token,
    required int subjectId,
    required String questionText,
    required String choiceA,
    required String choiceB,
    required String choiceC,
    required String choiceD,
    required String correctAnswer,
    required String difficulty,
    required String usageType,
    String topic = '',
    String sourceReference = '',
    String rationale = '',
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/exams/academic/subjects/$subjectId/question-bank/'),
      headers: _headers(token),
      body: jsonEncode({
        'question_text': questionText,
        'choice_a': choiceA,
        'choice_b': choiceB,
        'choice_c': choiceC,
        'choice_d': choiceD,
        'correct_answer': correctAnswer,
        'difficulty': difficulty,
        'usage_type': usageType,
        'topic': topic,
        'source_reference': sourceReference,
        'rationale': rationale,
        'is_active': true,
      }),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return Map<String, dynamic>.from(jsonDecode(response.body));
    }

    throw Exception(_getErrorMessage(response, 'Failed to save the question.'));
  }

  static Future<Map<String, dynamic>> updateQuestionBankItem({
    required String token,
    required int itemId,
    required String questionText,
    required String choiceA,
    required String choiceB,
    required String choiceC,
    required String choiceD,
    required String correctAnswer,
    required String difficulty,
    required String usageType,
    String topic = '',
    String sourceReference = '',
    String rationale = '',
  }) async {
    final response = await http.patch(
      Uri.parse('$baseUrl/exams/academic/question-bank/$itemId/'),
      headers: _headers(token),
      body: jsonEncode({
        'question_text': questionText,
        'choice_a': choiceA,
        'choice_b': choiceB,
        'choice_c': choiceC,
        'choice_d': choiceD,
        'correct_answer': correctAnswer,
        'difficulty': difficulty,
        'usage_type': usageType,
        'topic': topic,
        'source_reference': sourceReference,
        'rationale': rationale,
      }),
    );

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(jsonDecode(response.body));
    }

    throw Exception(
      _getErrorMessage(response, 'Failed to update the question.'),
    );
  }

  static Future<void> deleteQuestionBankItem({
    required String token,
    required int itemId,
  }) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/exams/academic/question-bank/$itemId/'),
      headers: _headers(token),
    );

    if (response.statusCode == 200 || response.statusCode == 204) return;
    throw Exception(_getErrorMessage(response, 'Failed to delete the question.'));
  }

  static Future<int> deleteQuestionBankItems({
    required String token,
    required int subjectId,
    required List<int> itemIds,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/exams/academic/subjects/$subjectId/question-bank/bulk-delete/'),
      headers: _headers(token),
      body: jsonEncode({'question_bank_ids': itemIds}),
    );
    if (response.statusCode == 200) {
      return (jsonDecode(response.body) as Map)['deleted_count'] as int;
    }
    throw Exception(_getErrorMessage(response, 'Could not delete the selected questions.'));
  }

  static Future<Map<String, dynamic>> addQuestionBankItemsToTest({
    required String token,
    required int testId,
    required List<int> questionBankIds,
    int? sectionId,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/exams/academic/tests/$testId/question-bank/add/'),
      headers: _headers(token),
      body: jsonEncode({
        'question_bank_ids': questionBankIds,
        if (sectionId != null) 'section_id': sectionId,
      }),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return Map<String, dynamic>.from(jsonDecode(response.body));
    }

    throw Exception(
      _getErrorMessage(
        response,
        'Failed to add Question Bank items to the test.',
      ),
    );
  }

  // =========================================================
  // GET TESTS OF SUBJECT
  // =========================================================

  static Future<List<Map<String, dynamic>>> getTests({
    required String token,
    required int subjectId,
  }) async {
    final response = await http.get(
      Uri.parse(
        '$baseUrl/exams/'
        'academic/'
        'subjects/'
        '$subjectId/'
        'tests/',
      ),
      headers: _headers(token),
    );

    if (response.statusCode == 200) {
      return _decodeList(response);
    }

    throw Exception(_getErrorMessage(response, 'Failed to load tests.'));
  }

  // =========================================================
  // CREATE TEST
  // =========================================================

  static Future<Map<String, dynamic>> createTest({
    required String token,
    required int subjectId,
    required String title,
    required String description,
    required int qualifyingScore,
    required String examMode,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final response = await http.post(
      Uri.parse(
        '$baseUrl/exams/'
        'academic/'
        'subjects/'
        '$subjectId/'
        'tests/',
      ),
      headers: _headers(token),
      body: jsonEncode({
        'title': title,

        'description': description,

        'exam_mode': examMode,

        'qualifying_score': qualifyingScore,

        'start_date': startDate?.toIso8601String(),

        'end_date': endDate?.toIso8601String(),

        'is_active': true,
      }),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return Map<String, dynamic>.from(jsonDecode(response.body));
    }

    throw Exception(_getErrorMessage(response, 'Failed to create test.'));
  }

  // =========================================================
  // GET TEST DETAIL
  // =========================================================

  static Future<Map<String, dynamic>> getTest({
    required String token,
    required int testId,
  }) async {
    final response = await http.get(
      Uri.parse(
        '$baseUrl/exams/'
        'academic/'
        'tests/'
        '$testId/',
      ),
      headers: _headers(token),
    );

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(jsonDecode(response.body));
    }

    throw Exception(_getErrorMessage(response, 'Failed to load test.'));
  }

  // =========================================================
  // UPDATE TEST
  // =========================================================

  static Future<Map<String, dynamic>> updateTest({
    required String token,
    required int testId,
    String? title,
    String? description,
    int? qualifyingScore,
    String? examMode,
    DateTime? startDate,
    DateTime? endDate,
    bool? isActive,
  }) async {
    final data = <String, dynamic>{};

    if (title != null) {
      data['title'] = title;
    }

    if (description != null) {
      data['description'] = description;
    }

    if (qualifyingScore != null) {
      data['qualifying_score'] = qualifyingScore;
    }

    if (examMode != null) {
      data['exam_mode'] = examMode;
    }

    if (startDate != null) {
      data['start_date'] = startDate.toIso8601String();
    }

    if (endDate != null) {
      data['end_date'] = endDate.toIso8601String();
    }

    if (isActive != null) {
      data['is_active'] = isActive;
    }

    final response = await http.patch(
      Uri.parse(
        '$baseUrl/exams/'
        'academic/'
        'tests/'
        '$testId/',
      ),
      headers: _headers(token),
      body: jsonEncode(data),
    );

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(jsonDecode(response.body));
    }

    throw Exception(_getErrorMessage(response, 'Failed to update test.'));
  }

  // =========================================================
  // DELETE TEST
  // =========================================================

  static Future<void> deleteTest({
    required String token,
    required int testId,
  }) async {
    final response = await http.delete(
      Uri.parse(
        '$baseUrl/exams/'
        'academic/'
        'tests/'
        '$testId/',
      ),
      headers: _headers(token),
    );

    if (response.statusCode == 200 || response.statusCode == 204) {
      return;
    }

    throw Exception(_getErrorMessage(response, 'Failed to delete test.'));
  }

  // =========================================================
  // =========================================================
  // TEST QUESTIONS
  // =========================================================
  // =========================================================

  // =========================================================
  // GET TEST QUESTIONS
  // =========================================================

  static Future<List<Map<String, dynamic>>> getTestQuestions({
    required String token,
    required int testId,
  }) async {
    final response = await http.get(
      Uri.parse(
        '$baseUrl/exams/'
        'academic/'
        'tests/'
        '$testId/'
        'questions/',
      ),
      headers: _headers(token),
    );

    if (response.statusCode == 200) {
      return _decodeList(response);
    }

    throw Exception(
      _getErrorMessage(
        response,
        'Failed to load '
        'test questions.',
      ),
    );
  }

  // =========================================================
  // BLOOM'S TAXONOMY BLUEPRINT / TRACKER
  // =========================================================

  static Future<Map<String, dynamic>> getBloomBlueprint({
    required String token,
    required int testId,
  }) async {
    final response = await http.get(
      Uri.parse(
        '$baseUrl/exams/'
        'academic/'
        'tests/'
        '$testId/'
        'bloom-blueprint/',
      ),
      headers: _headers(token),
    );

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(jsonDecode(response.body));
    }

    throw Exception(
      _getErrorMessage(response, 'Failed to load Bloom taxonomy blueprint.'),
    );
  }

  static Future<Map<String, dynamic>> saveBloomBlueprint({
    required String token,
    required int testId,
    required Map<String, int> targets,
  }) async {
    final response = await http.put(
      Uri.parse(
        '$baseUrl/exams/'
        'academic/'
        'tests/'
        '$testId/'
        'bloom-blueprint/',
      ),
      headers: _headers(token),
      body: jsonEncode({'targets': targets}),
    );

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(jsonDecode(response.body));
    }

    throw Exception(
      _getErrorMessage(response, 'Failed to save Bloom taxonomy blueprint.'),
    );
  }

  // =========================================================
  // CREATE QUESTION
  // =========================================================

  static Future<Map<String, dynamic>> refreshBloomLabels({
    required String token,
    required int testId,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/exams/academic/tests/$testId/bloom-blueprint/'),
      headers: _headers(token),
      body: jsonEncode({'action': 'reclassify'}),
    );
    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(jsonDecode(response.body));
    }
    throw Exception(
      _getErrorMessage(response, 'Failed to refresh Bloom labels.'),
    );
  }

  static Future<Map<String, dynamic>> createQuestion({
    required String token,
    required int testId,
    required String questionText,
    required String choiceA,
    required String choiceB,
    required String choiceC,
    required String choiceD,
    required String correctAnswer,
    int? sectionId,
    int? order,
  }) async {
    final body = <String, dynamic>{
      'question_text': questionText,

      'choice_a': choiceA,

      'choice_b': choiceB,

      'choice_c': choiceC,

      'choice_d': choiceD,

      'correct_answer': correctAnswer,
      'section': sectionId,
    };

    if (order != null) {
      body['order'] = order;
    }

    final response = await http.post(
      Uri.parse(
        '$baseUrl/exams/'
        'academic/'
        'tests/'
        '$testId/'
        'questions/'
        'create/',
      ),
      headers: _headers(token),
      body: jsonEncode(body),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return Map<String, dynamic>.from(jsonDecode(response.body));
    }

    throw Exception(
      _getErrorMessage(
        response,
        'Failed to create '
        'question.',
      ),
    );
  }

  // =========================================================
  // UPDATE QUESTION
  // =========================================================

  static Future<Map<String, dynamic>> updateQuestion({
    required String token,
    required int questionId,
    required String questionText,
    required String choiceA,
    required String choiceB,
    required String choiceC,
    required String choiceD,
    required String correctAnswer,
    int? sectionId,
    int? order,
  }) async {
    final body = <String, dynamic>{
      'question_text': questionText,

      'choice_a': choiceA,

      'choice_b': choiceB,

      'choice_c': choiceC,

      'choice_d': choiceD,

      'correct_answer': correctAnswer,
      'section': sectionId,
    };

    if (order != null) {
      body['order'] = order;
    }

    final response = await http.patch(
      Uri.parse(
        '$baseUrl/exams/'
        'academic/'
        'questions/'
        '$questionId/',
      ),
      headers: _headers(token),
      body: jsonEncode(body),
    );

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(jsonDecode(response.body));
    }

    throw Exception(
      _getErrorMessage(
        response,
        'Failed to update '
        'question.',
      ),
    );
  }

  // =========================================================
  // DELETE QUESTION
  // =========================================================

  static Future<void> deleteQuestion({
    required String token,
    required int questionId,
  }) async {
    final response = await http.delete(
      Uri.parse(
        '$baseUrl/exams/'
        'academic/'
        'questions/'
        '$questionId/',
      ),
      headers: _headers(token),
    );

    if (response.statusCode == 200 || response.statusCode == 204) {
      return;
    }

    throw Exception(
      _getErrorMessage(
        response,
        'Failed to delete '
        'question.',
      ),
    );
  }

  // =========================================================
  // UPLOAD / REPLACE QUESTIONNAIRE
  // =========================================================

  static Future<List<Map<String, dynamic>>> uploadTestQuestions({
    required String token,
    required int testId,
    required Uint8List bytes,
    required String filename,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse(
        '$baseUrl/exams/'
        'academic/'
        'tests/'
        '$testId/'
        'upload-questions/',
      ),
    );

    request.headers['Authorization'] = 'Bearer $token';

    request.files.add(
      http.MultipartFile.fromBytes('file', bytes, filename: filename),
    );

    final streamedResponse = await request.send();

    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200 || response.statusCode == 201) {
      if (response.body.isEmpty) {
        return [];
      }

      return _decodeList(response);
    }

    throw Exception(
      _getErrorMessage(
        response,
        'Failed to upload '
        'questionnaire.',
      ),
    );
  }

  // =========================================================
  // =========================================================
  // TEST SCHEDULES / BATCHES
  // =========================================================
  // =========================================================

  // =========================================================
  // GET SCHEDULES
  // =========================================================

  static Future<List<Map<String, dynamic>>> getTestSchedules({
    required String token,
    required int testId,
  }) async {
    final response = await http.get(
      Uri.parse(
        '$baseUrl/exams/'
        'academic/'
        'tests/'
        '$testId/'
        'schedules/',
      ),
      headers: _headers(token),
    );

    if (response.statusCode == 200) {
      return _decodeList(response);
    }

    throw Exception(
      _getErrorMessage(
        response,
        'Failed to load '
        'test schedules.',
      ),
    );
  }

  // =========================================================
  // CREATE SCHEDULE / BATCH
  // =========================================================

  static Future<Map<String, dynamic>> createTestSchedule({
    required String token,
    required int testId,
    required DateTime scheduleDate,
    required String startTime,
    required String endTime,
    required int capacity,
    bool isActive = true,
  }) async {
    final response = await http.post(
      Uri.parse(
        '$baseUrl/exams/'
        'academic/'
        'tests/'
        '$testId/'
        'schedules/',
      ),
      headers: _headers(token),
      body: jsonEncode({
        'schedule_date': _dateOnly(scheduleDate),

        'start_time': startTime,

        'end_time': endTime,

        'capacity': capacity,

        'is_active': isActive,
      }),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return Map<String, dynamic>.from(jsonDecode(response.body));
    }

    throw Exception(
      _getErrorMessage(
        response,
        'Failed to create '
        'schedule.',
      ),
    );
  }

  // =========================================================
  // GET SCHEDULE DETAIL
  // =========================================================

  static Future<Map<String, dynamic>> getTestSchedule({
    required String token,
    required int scheduleId,
  }) async {
    final response = await http.get(
      Uri.parse(
        '$baseUrl/exams/'
        'academic/'
        'schedules/'
        '$scheduleId/',
      ),
      headers: _headers(token),
    );

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(jsonDecode(response.body));
    }

    throw Exception(
      _getErrorMessage(
        response,
        'Failed to load '
        'schedule.',
      ),
    );
  }

  // =========================================================
  // UPDATE SCHEDULE
  // =========================================================

  static Future<Map<String, dynamic>> updateTestSchedule({
    required String token,
    required int scheduleId,
    DateTime? scheduleDate,
    String? startTime,
    String? endTime,
    int? capacity,
    bool? isActive,
  }) async {
    final body = <String, dynamic>{};

    if (scheduleDate != null) {
      body['schedule_date'] = _dateOnly(scheduleDate);
    }

    if (startTime != null) {
      body['start_time'] = startTime;
    }

    if (endTime != null) {
      body['end_time'] = endTime;
    }

    if (capacity != null) {
      body['capacity'] = capacity;
    }

    if (isActive != null) {
      body['is_active'] = isActive;
    }

    final response = await http.patch(
      Uri.parse(
        '$baseUrl/exams/'
        'academic/'
        'schedules/'
        '$scheduleId/',
      ),
      headers: _headers(token),
      body: jsonEncode(body),
    );

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(jsonDecode(response.body));
    }

    throw Exception(
      _getErrorMessage(
        response,
        'Failed to update '
        'schedule.',
      ),
    );
  }

  // =========================================================
  // DELETE SCHEDULE
  // =========================================================

  static Future<void> deleteTestSchedule({
    required String token,
    required int scheduleId,
  }) async {
    final response = await http.delete(
      Uri.parse(
        '$baseUrl/exams/'
        'academic/'
        'schedules/'
        '$scheduleId/',
      ),
      headers: _headers(token),
    );

    if (response.statusCode == 200 || response.statusCode == 204) {
      return;
    }

    throw Exception(
      _getErrorMessage(
        response,
        'Failed to delete '
        'schedule.',
      ),
    );
  }

  // =========================================================
  // =========================================================
  // BATCH STUDENTS
  // =========================================================
  // =========================================================

  // =========================================================
  // AVAILABLE ENROLLED STUDENTS
  // =========================================================

  static Future<List<Map<String, dynamic>>> getBatchAvailableStudents({
    required String token,
    required int scheduleId,
  }) async {
    final response = await http.get(
      Uri.parse(
        '$baseUrl/exams/'
        'academic/'
        'schedules/'
        '$scheduleId/'
        'available-students/',
      ),
      headers: _headers(token),
    );

    if (response.statusCode == 200) {
      return _decodeList(response);
    }

    throw Exception(
      _getErrorMessage(
        response,
        'Failed to load '
        'available students.',
      ),
    );
  }

  // =========================================================
  // GET PARTICIPANTS
  // =========================================================

  static Future<List<Map<String, dynamic>>> getBatchParticipants({
    required String token,
    required int scheduleId,
  }) async {
    final response = await http.get(
      Uri.parse(
        '$baseUrl/exams/'
        'academic/'
        'schedules/'
        '$scheduleId/'
        'participants/',
      ),
      headers: _headers(token),
    );

    if (response.statusCode == 200) {
      return _decodeList(response);
    }

    throw Exception(
      _getErrorMessage(
        response,
        'Failed to load '
        'batch participants.',
      ),
    );
  }

  // =========================================================
  // ADD STUDENTS TO BATCH
  // =========================================================

  static Future<Map<String, dynamic>> addStudentsToBatch({
    required String token,
    required int scheduleId,
    required List<int> studentIds,
  }) async {
    final response = await http.post(
      Uri.parse(
        '$baseUrl/exams/'
        'academic/'
        'schedules/'
        '$scheduleId/'
        'participants/',
      ),
      headers: _headers(token),
      body: jsonEncode({'student_ids': studentIds}),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return Map<String, dynamic>.from(jsonDecode(response.body));
    }

    throw Exception(
      _getErrorMessage(
        response,
        'Failed to add '
        'students to batch.',
      ),
    );
  }

  // =========================================================
  // REMOVE STUDENT FROM BATCH
  // =========================================================

  static Future<void> removeStudentFromBatch({
    required String token,
    required int scheduleId,
    required int studentId,
  }) async {
    final response = await http.delete(
      Uri.parse(
        '$baseUrl/exams/'
        'academic/'
        'schedules/'
        '$scheduleId/'
        'participants/'
        '$studentId/',
      ),
      headers: _headers(token),
    );

    if (response.statusCode == 200 || response.statusCode == 204) {
      return;
    }

    throw Exception(
      _getErrorMessage(
        response,
        'Failed to remove '
        'student from batch.',
      ),
    );
  }

  // =========================================================
  // =========================================================
  // PDF / PAPER GENERATION
  // =========================================================
  // =========================================================

  // =========================================================
  // GENERATE SINGLE STUDENT PAPER
  //
  // Returns PDF bytes.
  // =========================================================

  static Future<Uint8List> generateTestPaper({
    required String token,
    required int testId,
    List<int>? studentIds,
  }) async {
    final response = await http.post(
      Uri.parse(
        '$baseUrl/exams/'
        'academic/'
        'tests/'
        '$testId/'
        'paper/',
      ),
      headers: _headers(token),
      body: jsonEncode({if (studentIds != null) 'student_ids': studentIds}),
    );

    if (response.statusCode == 200) {
      return response.bodyBytes;
    }

    throw Exception(
      _getErrorMessage(
        response,
        'Failed to generate '
        'test paper.',
      ),
    );
  }

  // =========================================================
  // GENERATE BATCH PAPER
  //
  // Only students assigned to selected batch.
  // Returns PDF bytes.
  // =========================================================

  static Future<Uint8List> generateBatchPaper({
    required String token,
    required int testId,
    required int scheduleId,
  }) async {
    final response = await http.post(
      Uri.parse(
        '$baseUrl/exams/'
        'academic/'
        'tests/'
        '$testId/'
        'schedules/'
        '$scheduleId/'
        'generate-paper/',
      ),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      return response.bodyBytes;
    }

    throw Exception(
      _getErrorMessage(
        response,
        'Failed to generate '
        'batch paper.',
      ),
    );
  }

  // =========================================================
  // =========================================================
  // ACADEMIC RESULTS
  // =========================================================
  // =========================================================

  // =========================================================
  // GET RESULTS
  // =========================================================

  static Future<List<Map<String, dynamic>>> getAcademicResults({
    required String token,
    int? testId,
    int? subjectId,
  }) async {
    final queryParameters = <String, String>{};

    if (testId != null) {
      queryParameters['test'] = testId.toString();
    }

    if (subjectId != null) {
      queryParameters['subject'] = subjectId.toString();
    }

    final uri =
        Uri.parse(
          '$baseUrl/exams/'
          'academic-results/',
        ).replace(
          queryParameters: queryParameters.isEmpty ? null : queryParameters,
        );

    final response = await http.get(uri, headers: _headers(token));

    if (response.statusCode == 200) {
      return _decodeList(response);
    }

    throw Exception(
      _getErrorMessage(
        response,
        'Failed to load '
        'academic results.',
      ),
    );
  }

  // =========================================================
  // CREATE / SAVE RESULT
  // =========================================================

  static Future<Map<String, dynamic>> getAcademicResultDetails({
    required String token,
    required int resultId,
  }) async {
    final response = await http
        .get(
          Uri.parse('$baseUrl/exams/academic-results/$resultId/'),
          headers: _headers(token),
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(jsonDecode(response.body));
    }

    throw Exception(_getErrorMessage(response, 'Failed to load item answers.'));
  }

  static Future<Map<String, dynamic>> createAcademicResult({
    required String token,
    required int testId,
    required int studentId,
    required int score,
    required int totalItems,
  }) async {
    final response = await http.post(
      Uri.parse(
        '$baseUrl/exams/'
        'academic-results/',
      ),
      headers: _headers(token),
      body: jsonEncode({
        'test': testId,

        'student': studentId,

        'score': score,

        'total_items': totalItems,
      }),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return Map<String, dynamic>.from(jsonDecode(response.body));
    }

    throw Exception(
      _getErrorMessage(
        response,
        'Failed to save '
        'academic result.',
      ),
    );
  }

  // =========================================================
  // UPDATE RESULT
  // =========================================================

  static Future<Map<String, dynamic>> updateAcademicResult({
    required String token,
    required int resultId,
    int? score,
    int? totalItems,
  }) async {
    final body = <String, dynamic>{};

    if (score != null) {
      body['score'] = score;
    }

    if (totalItems != null) {
      body['total_items'] = totalItems;
    }

    final response = await http.patch(
      Uri.parse(
        '$baseUrl/exams/'
        'academic-results/'
        '$resultId/',
      ),
      headers: _headers(token),
      body: jsonEncode(body),
    );

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(jsonDecode(response.body));
    }

    throw Exception(
      _getErrorMessage(
        response,
        'Failed to update '
        'academic result.',
      ),
    );
  }

  // =========================================================
  // HELPER - DATE ONLY
  // =========================================================

  static String _dateOnly(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');

    final month = date.month.toString().padLeft(2, '0');

    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }
  // =========================================================
  // ACADEMIC RESULTS & ANALYTICS
  // =========================================================

  static Future<Map<String, dynamic>> getAcademicAnalytics({
    required String token,
    required int testId,
  }) async {
    final response = await http.get(
      Uri.parse('$baseUrl/exams/academic/tests/$testId/analytics/'),
      headers: _headers(token),
    );

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(jsonDecode(response.body));
    }

    throw Exception(
      _getErrorMessage(response, 'Failed to load academic analytics.'),
    );
  }

  // =========================================================
  // ACADEMIC OMR SCANNER
  // =========================================================

  static Future<Map<String, dynamic>> scanAcademicOmr({
    required String token,
    required Uint8List imageBytes,
    String filename = 'academic_omr_scan.jpg',
    int? expectedTestId,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$baseUrl/exams/academic/omr/scan/'),
    );

    request.headers['Authorization'] = 'Bearer $token';
    if (expectedTestId != null) {
      request.fields['expected_test_id'] = expectedTestId.toString();
    }
    request.files.add(
      http.MultipartFile.fromBytes('image', imageBytes, filename: filename),
    );

    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);

    if (response.statusCode == 200) {
      return Map<String, dynamic>.from(jsonDecode(response.body));
    }

    throw Exception(
      _getErrorMessage(response, 'Failed to scan academic answer sheet.'),
    );
  }

  static Future<Map<String, dynamic>> saveAcademicOmrResult({
    required String token,
    required String paperToken,
    required List<Map<String, dynamic>> pages,
    bool replaceExisting = false,
  }) async {
    final response = await http.post(
      Uri.parse('$baseUrl/exams/academic/omr/save-result/'),
      headers: _headers(token),
      body: jsonEncode({
        'paper_token': paperToken,
        'pages': pages,
        'replace_existing': replaceExisting,
      }),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      return Map<String, dynamic>.from(jsonDecode(response.body));
    }

    if (response.statusCode == 409) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map) {
        return {...Map<String, dynamic>.from(decoded), '_conflict': true};
      }
    }

    throw Exception(
      _getErrorMessage(response, 'Failed to save academic OMR result.'),
    );
  }
}
