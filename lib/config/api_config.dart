import 'package:flutter/foundation.dart';

class ApiConfig {
  static String get baseUrl {
    const defined = String.fromEnvironment('API_BASE_URL');
    if (defined.isNotEmpty) {
      var clean = defined.trim().replaceAll(RegExp(r'/+$'), '');
      if (clean.startsWith('http://') && clean.contains('.sslip.io')) {
        clean = clean.replaceFirst('http://', 'https://');
      }
      return clean;
    }

    if (kIsWeb) return 'http://localhost:3000';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000';
    }
    return 'http://localhost:3000';
  }
}
