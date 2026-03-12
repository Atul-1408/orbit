import 'package:dio/dio.dart';
import '../core/api_config.dart';

/// API Exception class for standardized error handling
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final String? errorCode;

  ApiException({required this.message, this.statusCode, this.errorCode});

  @override
  String toString() => 'ApiException: $message (Status: $statusCode)';

  factory ApiException.fromDio(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError) {
      return ApiException(
        message: 'Connection failed. Please ensure the backend is running and the IP address (${ApiConfig.baseUrl}) is correct.',
      );
    }

    if (e.response != null) {
      return ApiException(
        message: e.response?.data['detail'] ?? 'An error occurred',
        statusCode: e.response?.statusCode,
        errorCode: e.response?.data['error'],
      );
    }
    return ApiException(
      message: 'Network error: ${e.message}',
    );
  }
}
