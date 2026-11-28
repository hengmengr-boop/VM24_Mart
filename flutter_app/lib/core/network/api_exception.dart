import 'package:dio/dio.dart';

/// A clean, UI-friendly error. Screens/blocs catch this instead of DioException.
class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  bool get isUnauthorized => statusCode == 401;

  /// Converts any DioException into a readable message.
  /// The backend always responds with { success: false, message: "..." }.
  factory ApiException.fromDio(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return ApiException('The server took too long to respond. Please try again.');

      case DioExceptionType.connectionError:
        return ApiException(
          'Cannot reach the server. Check your connection and the API address.',
        );

      case DioExceptionType.badResponse:
        final status = e.response?.statusCode;
        final data = e.response?.data;
        final message = (data is Map && data['message'] is String)
            ? data['message'] as String
            : 'Request failed ($status)';
        return ApiException(message, statusCode: status);

      case DioExceptionType.cancel:
        return ApiException('Request cancelled.');

      default:
        return ApiException('Unexpected error. Please try again.');
    }
  }

  @override
  String toString() => message;
}
