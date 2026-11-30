import 'package:dio/dio.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  factory ApiException.fromDioException(DioException e) {
    final response = e.response;
    final body = response?.data;
    if (body is Map<String, dynamic>) {
      final errors = body['errors'];
      if (errors is List && errors.isNotEmpty && errors.first is Map) {
        final detail = errors.first['detail'];
        if (detail is String && detail.trim().isNotEmpty) {
          return ApiException(detail, statusCode: response?.statusCode);
        }
      }
    }

    switch (e.type) {
      case DioExceptionType.connectionTimeout:
        return const ApiException('Connection timed out. Please try again.');
      case DioExceptionType.sendTimeout:
        return const ApiException('Request timed out while sending.');
      case DioExceptionType.receiveTimeout:
        return const ApiException('The server took too long to respond.');
      case DioExceptionType.connectionError:
        return const ApiException('No internet connection.');
      case DioExceptionType.cancel:
        return const ApiException('Request was cancelled.');
      case DioExceptionType.badCertificate:
        return const ApiException('Secure connection failed.');
      case DioExceptionType.badResponse:
        return _fromStatus(response?.statusCode);
      case DioExceptionType.transformTimeout:
        return const ApiException('The response took too long to process.');
      case DioExceptionType.unknown:
        return const ApiException('Something went wrong. Please try again.');
    }
  }

  static ApiException _fromStatus(int? code) {
    switch (code) {
      case 400:
        return const ApiException('Bad request.', statusCode: 400);
      case 406:
        return const ApiException('The server cannot return the requested format (406).', statusCode: 406);
      case 401:
        return const ApiException('Unauthorized. Please log in again.', statusCode: 401);
      case 403:
        return const ApiException('You do not have permission.', statusCode: 403);
      case 404:
        return const ApiException('Requested data was not found.', statusCode: 404);
      case 429:
        return const ApiException('Too many requests. Please slow down.', statusCode: 429);
      case 500:
      case 502:
      case 503:
        return ApiException('Server error. Please try again later ($code).', statusCode: code);
      default:
        return ApiException('Unexpected error ($code).', statusCode: code);
    }
  }

  @override
  String toString() => message;
}
