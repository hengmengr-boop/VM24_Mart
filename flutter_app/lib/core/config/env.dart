import 'package:flutter/foundation.dart';

/// Central place for environment configuration.
///
/// Override at run time without touching code:
///   flutter run --dart-define=API_URL=https://www.vm24onlinemart.com/api/v1
class Env {
  Env._();

  static const String _productionBaseUrl = 'https://backend-ivory-gamma-32.vercel.app/api/v1';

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

    return _productionBaseUrl;
  }

  /// Server origin without /api/v1, e.g. https://www.vm24onlinemart.com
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
