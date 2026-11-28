import 'package:dio/dio.dart';

import '../storage/token_storage.dart';

/// Automatically:
///  1. attaches `Authorization: Bearer <token>` to every request, and
///  2. clears the token + notifies the app when the server answers 401
///     (expired / invalid token) so the user is sent back to the login screen.
///
/// Requests made with `extra: {'skipAuth': true}` (login, signup) are left
/// alone, so a wrong password (401) is NOT treated as an expired session.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({required this.storage, required this.onUnauthorized});

  final TokenStorage storage;
  final void Function() onUnauthorized;

  String? _lastUnauthorizedToken;

  bool _skip(RequestOptions o) => o.extra['skipAuth'] == true;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!_skip(options)) {
      final token = await storage.read();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
        options.extra['vm24AuthToken'] = token;
        if (_lastUnauthorizedToken != token) _lastUnauthorizedToken = null;
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final requestToken = err.requestOptions.extra['vm24AuthToken'];
    if (err.response?.statusCode == 401 &&
        !_skip(err.requestOptions) &&
        requestToken is String &&
        requestToken.isNotEmpty &&
        requestToken != _lastUnauthorizedToken) {
      final activeToken = await storage.read();
      if (activeToken == requestToken) {
        // Ignore late 401s from an older request after a newer session was saved,
        // and emit only one logout signal for concurrent failures of this token.
        _lastUnauthorizedToken = requestToken;
        await storage.clear();
        onUnauthorized();
      }
    }
    handler.next(err);
  }
}
