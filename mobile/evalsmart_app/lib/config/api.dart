import 'package:flutter/foundation.dart';

class ApiConfig {
  static const String _overrideBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static String get baseUrl {
    // Use --dart-define when testing on a real phone or against a deployed API.
    // Example:
    // flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000/api/accounts
    if (_overrideBaseUrl.trim().isNotEmpty) {
      return _overrideBaseUrl.trim();
    }

    // Flutter Web runs in the browser on the same PC as Django.
    if (kIsWeb) {
      return 'http://127.0.0.1:8000/api/accounts';
    }

    // Android Emulator cannot use 127.0.0.1 to reach the PC.
    // 10.0.2.2 is the Android Emulator alias for the host machine.
    if (defaultTargetPlatform == TargetPlatform.android) {
  return 'http://192.168.1.11:8000/api/accounts';
}

    // iOS Simulator / desktop development can use localhost.
    return 'http://127.0.0.1:8000/api/accounts';
  }
}
