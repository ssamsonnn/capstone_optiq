import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:evalsmart_app/config/api.dart';

class CameraScanService {
  /// Only image scanning uses this deadline; saving grades is left unchanged.
  static Future<http.Response> uploadForReview(
    http.MultipartRequest request,
  ) async {
    final client = http.Client();
    try {
      return await (() async {
        final stream = await client.send(request);
        return http.Response.fromStream(stream);
      })().timeout(
        const Duration(seconds: 45),
        onTimeout: () {
          throw StateError(
            'Scanning took too long. Check the connection and retry. No grade was saved.',
          );
        },
      );
    } finally {
      client.close();
    }
  }

  static Future<Map<String, dynamic>> check({
    required String token,
    required String mode,
    required Uint8List bytes,
    int pageNumber = 1,
    String templateCode = 'DAT_L2_FORM_C',
  }) async {
    final client = http.Client();
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse(
          '${ApiConfig.baseUrl.replaceAll('/accounts', '')}/exams/omr/capture-check/',
        ),
      );
      request.headers['Authorization'] = 'Bearer $token';
      request.fields.addAll({
        'mode': mode,
        'page_number': '$pageNumber',
        'template_code': templateCode,
      });
      request.files.add(
        http.MultipartFile.fromBytes(
          'image',
          bytes,
          filename: 'camera_preview.jpg',
        ),
      );
      final response = await (() async {
        final stream = await client.send(request);
        return http.Response.fromStream(stream);
      })().timeout(const Duration(seconds: 8));
      final data = jsonDecode(response.body);
      if (response.statusCode != 200 || data is! Map) {
        throw StateError(
          data is Map
              ? (data['error'] ?? 'Camera check failed.').toString()
              : 'Camera check failed.',
        );
      }
      return Map<String, dynamic>.from(data);
    } finally {
      client
          .close(); // Also abort timed-out preview requests; never queue frames.
    }
  }
}
