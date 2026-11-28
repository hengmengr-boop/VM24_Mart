import 'package:flutter/foundation.dart';

/// Central place for environment configuration.
///
/// Override at run time without touching code:
///   flutter run --dart-define=API_URL=http://192.168.1.20:5000/api/v1
class Env {
  Env._();

  static String get baseUrl {
    const override = String.fromEnvironment('API_URL');
    if (override.isNotEmpty) {
      var url = override.trim();
      if (url.endsWith('/')) url = url.substring(0, url.length - 1);
      if (!url.endsWith('/api/v1')) {
        url = '$url/api/v1';
      }
      return url;
    }

    if (kIsWeb) return 'http://localhost:5000/api/v1';

    // The Android emulator reaches your PC through 10.0.2.2 (not "localhost").
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:5000/api/v1';
    }
    return 'http://localhost:5000/api/v1'; // iOS simulator / desktop
  }

  /// Server origin without /api/v1, e.g. http://10.0.2.2:5000
  static String get origin {
    final u = Uri.parse(baseUrl);
    return '${u.scheme}://${u.authority}';
  }

  /// Product images are stored as "/uploads/x.jpg" (relative) or full https URLs.
  static String assetUrl(String? path) {
    if (path == null || path.isEmpty) return '';
    if (path.startsWith('http')) return path;
    return '$origin$path';
  }
}
