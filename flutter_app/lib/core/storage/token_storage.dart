import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Stores the JWT in the platform's secure storage
/// (Keychain on iOS, Keystore-backed storage on Android).
/// Never store tokens in SharedPreferences.
class TokenStorage {
  TokenStorage([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  static const _tokenKey = 'access_token';
  final FlutterSecureStorage _storage;

  /// In-memory copy so every request doesn't hit the keystore.
  String? _cache;

  Future<String?> read() async => _cache ??= await _storage.read(key: _tokenKey);

  Future<void> save(String token) async {
    _cache = token;
    await _storage.write(key: _tokenKey, value: token);
  }

  Future<void> clear() async {
    _cache = null;
    await _storage.delete(key: _tokenKey);
  }
}
