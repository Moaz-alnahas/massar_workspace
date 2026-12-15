import 'package:dio/dio.dart';
import 'package:massar/app/core/utils/app_logger.dart';

/// A failed request. It still reads like the plain `Exception(message)` it
/// replaces (same `toString()`), but also carries the HTTP status and the
/// response body so callers can react to specific cases, e.g. a 403 that
/// means "confirm your phone number first".
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final dynamic data;

  const ApiException(this.message, {this.statusCode, this.data});

  factory ApiException.fromDio(DioException e, String message) => ApiException(
        message,
        statusCode: e.response?.statusCode,
        data: e.response?.data,
      );

  /// The `data` object of the API envelope (`{status, message, data}`).
  Map<String, dynamic>? get payload {
    final body = data;
    if (body is Map && body['data'] is Map) {
      return Map<String, dynamic>.from(body['data']);
    }
    return null;
  }

  /// What to show the user: the first field error of a 422 (e.g. "The name
  /// has already been taken."), otherwise the general message.
  String get displayMessage {
    final errors = payload;
    if (statusCode == 422 && errors != null) {
      for (final value in errors.values) {
        if (value is List && value.isNotEmpty) return value.first.toString();
      }
    }
    return message;
  }

  @override
  String toString() => 'Exception: $message';
}

/// Messages for problems that are not the API's own answer. They are written
/// in English like every other message and translated by `AppStrings.message`.
class NetworkMessages {
  static const noConnection =
      'Could not connect to the server. Check your internet connection and try again.';
  static const timeout = 'The server took too long to respond. Please try again.';
  static const serverProblem =
      'Something went wrong on our side. Please try again later.';
  static const generic = 'Something went wrong. Please try again.';
}

class DioService {
  final Dio _dio;

  DioService(this._dio);

  // ================================
  // GET
  // ================================
  Future<dynamic> get(String endpoint, {bool requiresAuth = false}) async {
    try {
      final response = await _dio.get(
        endpoint,
        options: Options(extra: {"requiresAuth": requiresAuth}),
      );
      return response.data;
    } on DioException catch (e) {
      throw ApiException.fromDio(e, haveErrorLogic(e));
    }
  }

  // ================================
  // POST
  // ================================
  Future<dynamic> post(
    String endpoint,
    dynamic body, {
    bool requiresAuth = false,
  }) async {
    try {
      final response = await _dio.post(
        endpoint,
        data: body,
        options: Options(extra: {"requiresAuth": requiresAuth}),
      );
      return response.data;
    } on DioException catch (e) {
      throw ApiException.fromDio(e, haveErrorLogic(e));
    }
  }

  // ================================
  // DELETE
  // ================================
  Future<dynamic> delete(String endpoint, {bool requiresAuth = false}) async {
    try {
      final response = await _dio.delete(
        endpoint,
        options: Options(extra: {"requiresAuth": requiresAuth}),
      );
      return response.data;
    } on DioException catch (e) {
      throw ApiException.fromDio(e, haveErrorLogic(e));
    }
  }

  // ================================
  // PUT
  // ================================
  Future<dynamic> put(
    String endpoint,
    dynamic body, {
    bool requiresAuth = false,
  }) async {
    try {
      final response = await _dio.put(
        endpoint,
        data: body,
        options: Options(extra: {"requiresAuth": requiresAuth}),
      );
      return response.data;
    } on DioException catch (e) {
      throw ApiException.fromDio(e, haveErrorLogic(e));
    }
  }

  // ================================
  // HANDLE ERRORS
  // ================================

  /// The message to show for a failed request.
  ///
  /// The API's own answer (`{status: false, message: ...}`: "Invalid
  /// credentials", "The code is incorrect.") is meant for people and is passed
  /// on. Anything else - a timeout, no internet, a crashed server, an HTML
  /// error page - becomes a plain sentence instead of a technical one.
  String haveErrorLogic(DioException e) {
    final response = e.response;

    if (response != null) {
      final body = response.data;
      final status = response.statusCode ?? 0;
      final message = body is Map ? body['message'] : null;

      appLog('⚠️  [DioService] $status ${response.requestOptions.path}');

      // The API's own envelope.
      if (body is Map && body['status'] == false && message is String && message.isNotEmpty) {
        return message;
      }
      if (status >= 500) return NetworkMessages.serverProblem;
      // Laravel's own short answers ("Unauthenticated.", "Too Many Attempts.").
      if (message is String && message.isNotEmpty) return message;
      return NetworkMessages.generic;
    }

    appLog('🚫 [DioService] ${e.type.name}');

    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return NetworkMessages.timeout;
      case DioExceptionType.connectionError:
      case DioExceptionType.badCertificate:
      case DioExceptionType.unknown:
        return NetworkMessages.noConnection;
      case DioExceptionType.cancel:
      case DioExceptionType.badResponse:
        return NetworkMessages.generic;
    }
  }
}
