import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:massar/app/core/secure_storage/secure_storage.dart';
import 'package:massar/app/core/utils/app_logger.dart';

/// Adds the saved login token to requests that ask for it (`requiresAuth`)
/// and, in debug builds only, logs each call with secrets hidden.
class ApiInterceptor extends Interceptor {
  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.extra['requiresAuth'] == true) {
      final token = await secureStorage.getToken();

      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }

    if (kDebugMode) {
      appLog('➡️  ${options.method} ${options.uri}');
      if (options.data != null) appLog('   body: ${redact(options.data)}');
    }

    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    if (kDebugMode) {
      appLog('✅ ${response.statusCode} ${response.requestOptions.path}');
      appLog('   ${redact(response.data)}');
    }

    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (kDebugMode) {
      appLog('❌ ${err.type.name} ${err.requestOptions.path} '
          'status=${err.response?.statusCode}');
    }

    handler.next(err);
  }
}
