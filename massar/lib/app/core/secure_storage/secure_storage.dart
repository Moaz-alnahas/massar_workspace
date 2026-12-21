import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:massar/app/core/auth/auth_user.dart';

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
  static const _keyLanguage = "app_language";
  static const _keyCatalog = "catalog_user_";
  static const _keyThemeMode = "app_theme_mode";

  Future<void> setToken(String token) async {
    await _storage.write(key: _keyToken, value: token);
  }

  Future<String?> getToken() async {
    return await _storage.read(key: _keyToken);
  }

  Future<void> deleteToken() async {
    await _storage.delete(key: _keyToken);
  }

  /// يحفظ جلسة الدخول كاملة: التوكن + المستخدم + حالة الدخول
  /// (used by login, email sign-up and phone verification).
  Future<void> saveSession(String token, AuthUser user) async {
    await setToken(token);
    await setUser(jsonEncode(user.toJson()));
    await setLoggedIn(true);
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

  /// تفضيلات التطبيق (اللغة والمظهر): تبقى بعد تسجيل الخروج عمداً
  Future<void> setLanguage(String code) async {
    await _storage.write(key: _keyLanguage, value: code);
  }

  Future<String?> getLanguage() async {
    return await _storage.read(key: _keyLanguage);
  }

  Future<void> setThemeMode(String mode) async {
    await _storage.write(key: _keyThemeMode, value: mode);
  }

  Future<String?> getThemeMode() async {
    return await _storage.read(key: _keyThemeMode);
  }

  /// مفضلة وتقييمات المستخدم لأماكن ملف البيانات المرفق (لكل حساب على حدة)
  Future<String?> getCatalogData(String userId) async {
    return await _storage.read(key: '$_keyCatalog$userId');
  }

  Future<void> setCatalogData(String userId, String json) async {
    await _storage.write(key: '$_keyCatalog$userId', value: json);
  }

  /// يحذف مفضلة وتقييمات المستخدم الحالي من الجهاز (عند حذف الحساب)
  Future<void> deleteCatalogData() async {
    final user = await getUser();
    if (user == null) return;
    await _storage.delete(key: '$_keyCatalog${(jsonDecode(user) as Map)['id']}');
  }

  /// حذف البيانات (لـ logout) — يمسح حالة الدخول والتوكن والمستخدم المخزن معاً
  Future<void> logout() async {
    await _storage.delete(key: _keyIsLoggedIn);
    await _storage.delete(key: _keyToken);
    await _storage.delete(key: _keyUser);
  }
}
