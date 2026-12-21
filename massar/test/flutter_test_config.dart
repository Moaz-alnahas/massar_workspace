import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:massar/app/core/secure_storage/secure_storage.dart';

/// Runs around every test file: each test starts with nothing remembered from
/// the secure storage of the one before.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  setUp(SecureStorage().clearCache);
  await testMain();
}
