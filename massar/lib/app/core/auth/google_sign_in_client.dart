// google_sign_in_client.dart
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:massar/app/core/config/app_config.dart';

/// Shows Google's account picker and returns the ID token the server checks.
/// A separate class so tests can replace it.
class GoogleSignInClient {
  bool _initialized = false;

  /// Null when the person closed the picker without choosing an account.
  Future<String?> idToken() async {
    if (!AppConfig.hasGoogleSignIn) {
      throw Exception('Google sign-in is not set up yet.');
    }

    final signIn = GoogleSignIn.instance;

    if (!_initialized) {
      await signIn.initialize(serverClientId: AppConfig.googleWebClientId);
      _initialized = true;
    }

    try {
      final account = await signIn.authenticate();
      final token = account.authentication.idToken;

      if (token == null || token.isEmpty) {
        throw Exception('Google sign-in failed. Please try again.');
      }

      return token;
    } on GoogleSignInException catch (e) {
      // Shows why in the run console (a wrong SHA-1 or client ID often
      // looks like "canceled" here).
      debugPrint('Google sign-in: ${e.code.name} ${e.description ?? ''}');
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        return null;
      }
      throw Exception('Google sign-in failed. Please try again.');
    }
  }

  /// Forgets the chosen Google account, so the next sign-in asks again.
  Future<void> signOut() async {
    if (_initialized) await GoogleSignIn.instance.signOut();
  }
}
