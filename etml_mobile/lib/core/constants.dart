import 'package:flutter/foundation.dart';

class ApiConstants {
  static const _apiOverride = String.fromEnvironment('API_BASE_URL');

  /// `--dart-define=API_BASE_URL=...` wins. The Android emulator reaches the
  /// host machine through 10.0.2.2; everything else uses localhost.
  static String get apiBaseUrl {
    if (_apiOverride.isNotEmpty) return _apiOverride;
    final android =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    return 'http://${android ? '10.0.2.2' : 'localhost'}:5000';
  }

  static const categories = [
    'Food',
    'Transport',
    'Bills',
    'Shopping',
    'Health',
    'Entertainment',
    'Education',
    'Other',
  ];
}
