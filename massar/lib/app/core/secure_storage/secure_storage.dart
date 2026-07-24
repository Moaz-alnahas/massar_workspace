import 'package:flutter_secure_storage/flutter_secure_storage.dart';

final secureStorage = SecureStorage();

class SecureStorage {
  SecureStorage._privateConstructor();

  // Create a static instance of the class
  static final SecureStorage _instance = SecureStorage._privateConstructor();

  // Provide a factory constructor to return the same instance
  factory SecureStorage() {
    return _instance;
  }
  final FlutterSecureStorage _storage = FlutterSecureStorage();
  static const _keyIsLoggedIn = "is_logged_in";
  static const _keyToken = "token";
  static const _keyUser = "cached_user";

  Future<void> setToken(String token) async {
    await _storage.write(key: _keyToken, value: token);
  }

  Future<String?> getToken() async {
    return await _storage.read(key: _keyToken);
  }

  Future<void> deleteToken() async {
    await _storage.delete(key: _keyToken);
  }

  /// حفظ بيانات المستخدم المسجل دخوله (كـ JSON)
  Future<void> setUser(String userJson) async {
    await _storage.write(key: _keyUser, value: userJson);
  }

  /// قراءة بيانات المستخدم المخزنة
  Future<String?> getUser() async {
    return await _storage.read(key: _keyUser);
  }

  /// حفظ حالة تسجيل الدخول
  Future<void> setLoggedIn(bool value) async {
    await _storage.write(
      key: _keyIsLoggedIn,
      value: value.toString(),
    );
  }

  /// قراءة حالة تسجيل الدخول
  Future<bool> getLoggedIn() async {
    final value = await _storage.read(key: _keyIsLoggedIn);
    return value == "true";
  }

  /// حذف البيانات (لـ logout) — يمسح حالة الدخول والتوكن والمستخدم المخزن معاً
  Future<void> logout() async {
    await _storage.delete(key: _keyIsLoggedIn);
    await _storage.delete(key: _keyToken);
    await _storage.delete(key: _keyUser);
  }
}
