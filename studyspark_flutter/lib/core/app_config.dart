import 'package:flutter/foundation.dart';

class AppConfig {
  static const String envApiBaseUrl =
      String.fromEnvironment('API_BASE_URL', defaultValue: '');

  static String get defaultBaseUrl {
    if (envApiBaseUrl.isNotEmpty) return envApiBaseUrl;
    if (kIsWeb) return 'http://localhost:8080';
    return 'http://10.0.2.2:8080';
  }
}
