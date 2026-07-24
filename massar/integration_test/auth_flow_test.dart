// Milestone 2 verification: exercises the real widget tree, the real
// AuthRepository/AuthService/DioService network stack, and the real
// SecureStorage against a live backend. Written because OS-level text
// input injection (adb `input text`/keyevent) does not reach the
// FlutterView on this LDPlayer image (its bundled IME is a Pinyin
// composition engine with no ASCII-passthrough alternative installed),
// so WidgetTester.enterText() is used instead to drive real input.
//
// Requires a reachable backend at the configured debug base URL and a
// pre-registered test account (see docs/CHANGELOG.md Milestone 2 entry
// for the exact account used during verification).
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:massar/app/core/auth/auth_repository.dart';
import 'package:massar/app/core/bloc/app_bloc.dart';
import 'package:massar/app/core/bloc/app_event.dart';
import 'package:massar/app/core/bloc/app_state.dart';
import 'package:massar/app/core/di.dart';
import 'package:massar/app/core/secure_storage/secure_storage.dart';
import 'package:massar/app/presentation/login_screen/view/login_screen.dart';
import 'package:massar/app/widget/login_btn.dart';
import 'package:massar/main.dart' as app;

const testEmail = 'qa.milestone2@example.com';
const testPassword = 'TestPass123';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // The seeded test offer's image file is missing from backend storage
  // (pre-existing data issue, unrelated to auth), which raises a
  // NetworkImageLoadException the test framework would otherwise treat as
  // a test failure. Auth-flow correctness doesn't depend on images loading,
  // so that specific exception is filtered here; anything else still fails
  // the test normally.
  final originalOnError = FlutterError.onError;
  setUp(() {
    FlutterError.onError = (FlutterErrorDetails details) {
      if (details.exception is NetworkImageLoadException) return;
      originalOnError?.call(details);
    };
  });
  tearDown(() {
    FlutterError.onError = originalOnError;
  });

  testWidgets(
    'complete auth flow: guest browsing -> login -> token+user persisted -> '
    'token attached to authenticated requests -> restart keeps session -> '
    'logout clears token and cached user',
    (tester) async {
      // Start from a guaranteed-clean session.
      await secureStorage.logout();

      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 4));

      // ---- 1. Guest browsing: Login button visible, no forced redirect ----
      expect(
        find.byType(LoginBtn),
        findsOneWidget,
        reason: 'Guest should see a Login button, not be forced to log in',
      );

      // ---- 2. Open Login screen ----
      await tester.tap(find.byType(LoginBtn));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);

      // ---- 3. Enter credentials (via the framework, not the OS IME) and submit ----
      final fields = find.byType(TextField);
      expect(fields, findsNWidgets(2));
      await tester.enterText(fields.at(0), testEmail);
      await tester.enterText(fields.at(1), testPassword);
      await tester.pumpAndSettle();

      final submitButton = find.widgetWithText(ElevatedButton, 'Login');
      expect(submitButton, findsOneWidget);
      await tester.tap(submitButton);
      await tester.pumpAndSettle(const Duration(seconds: 6));

      // ---- 4. Login succeeded: screen popped, no error shown ----
      expect(find.byType(LoginScreen), findsNothing,
          reason: 'Successful login should pop back to the previous screen');

      // ---- 5. Token + user were saved securely ----
      final token = await secureStorage.getToken();
      final userJson = await secureStorage.getUser();
      final isLoggedIn = await secureStorage.getLoggedIn();

      expect(token, isNotNull);
      expect(token!.isNotEmpty, isTrue);
      expect(userJson, isNotNull);
      expect(userJson, contains(testEmail));
      expect(isLoggedIn, isTrue);

      // ---- 6. Returned to previous screen with the state updated automatically ----
      // (HomePage's AppBar is BlocBuilder-driven; LoginBtn should now be gone.)
      expect(find.byType(LoginBtn), findsNothing,
          reason:
              'After login, Home should reactively show the logged-in state');

      // ---- 7. Token is attached automatically to authenticated requests ----
      // logout() is the one call in the app that requires auth; a 401 would
      // throw here and fail the test.
      await locator<AuthRepository>().logout();
      // The call above revokes the token server-side for step 7's purposes
      // only; re-login so the persistence/logout assertions below exercise
      // a fresh, still-locally-valid session.
      final (reloginToken, reloginUser) =
          await locator<AuthRepository>().login(testEmail, testPassword);
      await secureStorage.setToken(reloginToken);
      await secureStorage.setUser(jsonEncode(reloginUser.toJson()));
      await secureStorage.setLoggedIn(true);

      // ---- 8. App restart keeps the user logged in ----
      // Simulates the exact check main.dart performs on a cold start.
      final restartBloc = AppBloc(locator<AuthRepository>());
      restartBloc.add(OnstatedApp());
      await Future.delayed(const Duration(seconds: 3));
      expect(restartBloc.state, isA<IsLoggedIn>(),
          reason: 'A fresh AppBloc reading persisted storage should '
              'immediately resolve to IsLoggedIn after a restart');
      await restartBloc.close();

      // ---- 9. Logout clears both the token and the cached user ----
      final appBlocContext = tester.element(find.byType(Scaffold).first);
      appBlocContext.read<AppBloc>().add(LogoutRequested());
      await tester.pumpAndSettle(const Duration(seconds: 3));

      final tokenAfterLogout = await secureStorage.getToken();
      final userAfterLogout = await secureStorage.getUser();
      final loggedInAfterLogout = await secureStorage.getLoggedIn();

      expect(tokenAfterLogout, isNull);
      expect(userAfterLogout, isNull);
      expect(loggedInAfterLogout, isFalse);

      // ---- 10. Back to guest state in the UI, browsing still works ----
      expect(find.byType(LoginBtn), findsOneWidget,
          reason: 'After logout, Home should reactively show guest state '
              'again with no app restart needed');
    },
  );
}
