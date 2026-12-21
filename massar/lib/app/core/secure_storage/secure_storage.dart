import 'dart:convert';

import 'package:flutter/foundation.dart';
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

  /// What was already read or written. Every read of the phone's encrypted
  /// storage is slow, and the token and user are needed by nearly every
  /// screen, so each value is read from the phone only once.
  final Map<String, Future<String?>> _cache = {};

  Future<String?> _read(String key) {
    final cached = _cache[key];
    if (cached != null) return cached;
    final reading = _storage.read(key: key);
    _cache[key] = reading;
    return reading.onError((Object error, StackTrace stack) {
      _forget(key, reading); // the next read tries the phone again
      Error.throwWithStackTrace(error, stack);
    });
  }

  /// Saves [value]; null deletes the key.
  Future<void> _write(String key, String? value) async {
    final current = _cache[key] = Future.value(value);
    try {
      value == null
          ? await _storage.delete(key: key)
          : await _storage.write(key: key, value: value);
    } catch (_) {
      _forget(key, current); // not saved: do not pretend it was
      rethrow;
    }
  }

  void _forget(String key, Future<String?> value) {
    if (identical(_cache[key], value)) _cache.remove(key);
  }

  /// For tests, which replace the stored values between runs.
  @visibleForTesting
  void clearCache() => _cache.clear();

  Future<void> setToken(String token) async {
    await _write(_keyToken, token);
  }

  Future<String?> getToken() async {
    return await _read(_keyToken);
  }

  Future<void> deleteToken() async {
    await _write(_keyToken, null);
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
    await _write(_keyUser, userJson);
  }

  /// قراءة بيانات المستخدم المخزنة
  Future<String?> getUser() async {
    return await _read(_keyUser);
  }

  /// حفظ حالة تسجيل الدخول
  Future<void> setLoggedIn(bool value) async {
    await _write(_keyIsLoggedIn, value.toString());
  }

  /// قراءة حالة تسجيل الدخول
  Future<bool> getLoggedIn() async {
    final value = await _read(_keyIsLoggedIn);
    return value == "true";
  }

  /// تفضيلات التطبيق (اللغة والمظهر): تبقى بعد تسجيل الخروج عمداً
  Future<void> setLanguage(String code) async {
    await _write(_keyLanguage, code);
  }

  Future<String?> getLanguage() async {
    return await _read(_keyLanguage);
  }

  Future<void> setThemeMode(String mode) async {
    await _write(_keyThemeMode, mode);
  }

  Future<String?> getThemeMode() async {
    return await _read(_keyThemeMode);
  }

  /// مفضلة وتقييمات المستخدم لأماكن ملف البيانات المرفق (لكل حساب على حدة)
  Future<String?> getCatalogData(String userId) async {
    return await _read('$_keyCatalog$userId');
  }

  Future<void> setCatalogData(String userId, String json) async {
    await _write('$_keyCatalog$userId', json);
  }

  /// يحذف مفضلة وتقييمات المستخدم الحالي من الجهاز (عند حذف الحساب)
  Future<void> deleteCatalogData() async {
    final user = await getUser();
    if (user == null) return;
    await _write('$_keyCatalog${(jsonDecode(user) as Map)['id']}', null);
  }

  /// حذف البيانات (لـ logout) — يمسح حالة الدخول والتوكن والمستخدم المخزن معاً
  Future<void> logout() async {
    await _write(_keyIsLoggedIn, null);
    await _write(_keyToken, null);
    await _write(_keyUser, null);
  }
}
