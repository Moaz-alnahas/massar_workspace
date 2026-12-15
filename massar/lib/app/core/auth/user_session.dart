import 'dart:async';
import 'dart:convert';

import 'package:massar/app/core/auth/auth_user.dart';
import 'package:massar/app/core/secure_storage/secure_storage.dart';

/// The signed-in user as this device knows it, and a stream that tells every
/// screen showing them (Home's avatar, the Profile tab, Edit profile) when
/// their name or photo changed, so all of them update at once.
abstract final class UserSession {
  static final _changes = StreamController<AuthUser>.broadcast();

  /// Every user saved with [save], in order.
  static Stream<AuthUser> get changes => _changes.stream;

  /// Keeps [user] on the device and tells the screens.
  static Future<void> save(AuthUser user) async {
    await secureStorage.setUser(jsonEncode(user.toJson()));
    _changes.add(user);
  }
}
