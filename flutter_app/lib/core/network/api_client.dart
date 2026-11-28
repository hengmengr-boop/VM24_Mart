import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../config/env.dart';
import '../storage/token_storage.dart';
import 'api_exception.dart';
import 'auth_interceptor.dart';

/// The single HTTP entry point for the whole app.
///
/// Every method returns the decoded JSON body (`Map<String, dynamic>`)
/// and throws [ApiException] on failure, so callers never touch Dio errors.
class ApiClient {
  ApiClient(TokenStorage storage)
      : dio = Dio(
          BaseOptions(
            baseUrl: Env.baseUrl,
            connectTimeout: const Duration(seconds: 15),
            receiveTimeout: const Duration(seconds: 20),
            headers: {'Accept': 'application/json'},
            contentType: Headers.jsonContentType,
          ),
        ) {
    dio.interceptors.add(
      AuthInterceptor(
        storage: storage,
        onUnauthorized: () => _unauthorized.add(null),
      ),
    );

    if (kDebugMode) {
      // Logs only the request line / status. Bodies are off on purpose,
      // so passwords and tokens never appear in the console.
      dio.interceptors.add(
        LogInterceptor(
          requestHeader: false,
          requestBody: false,
          responseHeader: false,
          responseBody: false,
          error: true,
        ),
      );
    }
  }

  final Dio dio;

  final _unauthorized = StreamController<void>.broadcast();

  /// Emits whenever the server rejects our token (401). AuthBloc listens
  /// to this and logs the user out.
  Stream<void> get onUnauthorized => _unauthorized.stream;

  Options _options(bool skipAuth) => Options(extra: {'skipAuth': skipAuth});

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? query,
    bool skipAuth = false,
  }) =>
      _run(() => dio.get<dynamic>(path, queryParameters: query, options: _options(skipAuth)));

  Future<Map<String, dynamic>> post(
    String path, {
    Object? data,
    bool skipAuth = false,
  }) =>
      _run(() => dio.post<dynamic>(path, data: data, options: _options(skipAuth)));

  Future<Map<String, dynamic>> patch(
    String path, {
    Object? data,
    bool skipAuth = false,
  }) =>
      _run(() => dio.patch<dynamic>(path, data: data, options: _options(skipAuth)));

  Future<Map<String, dynamic>> put(
    String path, {
    Object? data,
    bool skipAuth = false,
  }) =>
      _run(() => dio.put<dynamic>(path, data: data, options: _options(skipAuth)));

  Future<Map<String, dynamic>> delete(
    String path, {
    bool skipAuth = false,
  }) =>
      _run(() => dio.delete<dynamic>(path, options: _options(skipAuth)));

  /// Multipart upload (images).
  Future<Map<String, dynamic>> upload(String path, FormData form) =>
      _run(() => dio.post<dynamic>(path, data: form, options: _options(false)));

  Future<Map<String, dynamic>> _run(
    Future<Response<dynamic>> Function() call,
  ) async {
    try {
      final res = await call();
      final body = res.data;
      return body is Map<String, dynamic> ? body : <String, dynamic>{}; // 204 -> {}
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  void dispose() => _unauthorized.close();
}
