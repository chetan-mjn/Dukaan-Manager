import 'package:dio/dio.dart';

class ApiException implements Exception {
  const ApiException({required this.message, this.statusCode});

  final String message;
  final int? statusCode;

  factory ApiException.fromDio(DioException error) {
    final status = error.response?.statusCode;
    if (status == 401) {
      return const ApiException(
        statusCode: 401,
        message: 'Email or password is incorrect, or your session has expired.',
      );
    }
    if (status == 409) {
      final path = error.requestOptions.path;
      if (path == '/api/v1/auth/register') {
        return const ApiException(
          statusCode: 409,
          message: 'An account with this email already exists.',
        );
      }
      if (path.startsWith('/api/v1/categories/')) {
        return const ApiException(
          statusCode: 409,
          message:
              'This category is assigned to products and cannot be deleted.',
        );
      }
      if (path.startsWith('/api/v1/products')) {
        return const ApiException(
          statusCode: 409,
          message: 'A product with this barcode already exists in your shop.',
        );
      }
      return const ApiException(
        statusCode: 409,
        message: 'This change conflicts with an existing record.',
      );
    }
    if (status == 422) {
      return const ApiException(
        statusCode: 422,
        message: 'Please check the information you entered.',
      );
    }
    if (status != null && status >= 500) {
      return const ApiException(
        statusCode: 500,
        message: 'The service is temporarily unavailable. Please try again.',
      );
    }
    if (status == 404) {
      return const ApiException(
        statusCode: 404,
        message: 'The requested record was not found in your shop.',
      );
    }
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      return const ApiException(
        message:
            'The backend request timed out. Check the connection and retry.',
      );
    }
    if (error.response == null) {
      return const ApiException(
        message:
            'Could not reach the server. Check your connection and try again.',
      );
    }
    return ApiException(
      statusCode: status,
      message: 'The request could not be completed. Please try again.',
    );
  }

  @override
  String toString() => message;
}
