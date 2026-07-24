// ignore_for_file: avoid_print

import 'package:dio/dio.dart';

class DioService {
  final Dio _dio;

  DioService(this._dio);

  // ================================
  // GET
  // ================================
  Future<dynamic> get(String endpoint, {bool requiresAuth = false}) async {
    try {
      print("🌍 FULL URL => ${_dio.options.baseUrl}$endpoint");

      final response = await _dio.get(
        endpoint,
        options: Options(
          extra: {"requiresAuth": requiresAuth},
        ),
      );

      print("✅ SUCCESS");
      print("📦 DATA => ${response.data}");

      return response.data;
    } on DioException catch (e) {
      print("❌ DIO ERROR");
      print("❌ TYPE => ${e.type}");
      print("❌ MESSAGE => ${e.message}");
      print("❌ RESPONSE => ${e.response?.data}");
      print("❌ STATUS => ${e.response?.statusCode}");

      throw Exception(haveErrorLogic(e));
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
        options: Options(
          extra: {"requiresAuth": requiresAuth},
        ),
      );
      return response.data;
    } on DioException catch (e) {
      throw Exception(haveErrorLogic(e));
    }
  }

  // ================================
  // DELETE
  // ================================
  Future<dynamic> delete(String endpoint, {bool requiresAuth = false}) async {
    try {
      print("📕 [DELETE] Request => $endpoint");

      final response = await _dio.delete(
        endpoint,
        options: Options(extra: {"requiresAuth": requiresAuth}),
      );
      statusOfLog(response, "DELETE");
      return response.data;
    } on DioException catch (e) {
      print("❌ [DELETE] Error => ${e.response?.statusCode} | ${e.message}");
      print("❌ [DELETE] Response => ${e.response?.data}");
      throw Exception(haveErrorLogic(e));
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
      print("📙 [PUT] Request => $endpoint");
      print("📦 [PUT] Body => $body");

      final response = await _dio.put(
        endpoint,
        data: body,
        options: Options(extra: {"requiresAuth": requiresAuth}),
      );
      statusOfLog(response, "PUT");
      return response.data;
    } on DioException catch (e) {
      print("❌ [PUT] Error => ${e.response?.statusCode} | ${e.message}");
      print("❌ [PUT] Response => ${e.response?.data}");
      throw Exception(haveErrorLogic(e));
    }
  }

  // ================================
  // LOG SUCCESSFUL RESPONSE
  // ================================
  void statusOfLog(Response response, String method) {
    print("✅ [$method] Status Code: ${response.statusCode}");
    print("📨 [$method] Response Body: ${response.data}");
  }

  // ================================
  // HANDLE ERRORS
  // ================================
  String haveErrorLogic(DioException e) {
    if (e.response != null) {
      print("⚠️ [DioService] DioException response detected:");
      print("   🔸 Status Code: ${e.response?.statusCode}");
      print("   🔸 Data: ${e.response?.data}");
      print("   🔸 Message: ${e.response?.statusMessage}");

      if (e.response?.data is Map<String, dynamic>) {
        return e.response?.data["message"] ?? "حدث خطأ في الطلب";
      }
      return e.response?.statusMessage ?? "حدث خطأ في الطلب";
    }

    print("🚫 [DioService] Network error: ${e.message}");
    return e.message ?? "فشل الاتصال بالسيرفر";
  }
}
