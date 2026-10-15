import 'dart:convert';

import 'package:http/http.dart' as http;

class PhLocationItem {
  final String code;
  final String name;

  const PhLocationItem({
    required this.code,
    required this.name,
  });

  factory PhLocationItem.fromJson(Map<String, dynamic> json) {
    return PhLocationItem(
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
    );
  }
}

class PhLocationService {
  static const String _baseUrl = 'https://psgc.cloud/api/v2';
  static const Duration _timeout = Duration(seconds: 15);

  static Future<List<PhLocationItem>> getRegions() {
    return _getItems('$_baseUrl/regions');
  }

  static Future<List<PhLocationItem>> getProvinces(String regionCode) {
    return _getItems('$_baseUrl/regions/$regionCode/provinces');
  }

  static Future<List<PhLocationItem>> getCitiesMunicipalitiesByProvince(
    String provinceCode,
  ) {
    return _getItems(
      '$_baseUrl/provinces/$provinceCode/cities-municipalities',
    );
  }

  static Future<List<PhLocationItem>> getCitiesMunicipalitiesByRegion(
    String regionCode,
  ) {
    return _getItems(
      '$_baseUrl/regions/$regionCode/cities-municipalities',
    );
  }

  static Future<List<PhLocationItem>> getBarangays(
    String cityMunicipalityCode,
  ) {
    return _getItems(
      '$_baseUrl/cities-municipalities/$cityMunicipalityCode/barangays',
    );
  }

  static Future<List<PhLocationItem>> _getItems(String url) async {
    try {
      final response = await http.get(
        Uri.parse(url),
        headers: const {
          'Accept': 'application/json',
        },
      ).timeout(_timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('Location service returned ${response.statusCode}.');
      }

      final decoded = jsonDecode(response.body);
      dynamic rawItems = decoded;

      if (decoded is Map<String, dynamic>) {
        rawItems = decoded['data'] ?? decoded['results'] ?? const [];
      }

      if (rawItems is! List) {
        throw Exception('Unexpected location service response.');
      }

      final items = rawItems
          .whereType<Map>()
          .map(
            (item) => PhLocationItem.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .where(
            (item) => item.code.isNotEmpty && item.name.isNotEmpty,
          )
          .toList();

      items.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );

      return items;
    } catch (error) {
      throw Exception(
        'Unable to load Philippine location list. Check your internet connection and try again.',
      );
    }
  }
}
