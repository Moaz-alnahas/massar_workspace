import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:massar/app/core/auth/auth_user.dart';
import 'package:massar/app/core/bloc/app_bloc.dart';
import 'package:massar/app/core/bloc/app_state.dart';
import 'package:massar/app/core/di.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/resource/theme_manager.dart';
import 'package:massar/app/core/secure_storage/secure_storage.dart';
import 'package:massar/app/screens/google_sign_in/bloc/google_sign_in_bloc.dart';
import 'package:massar/app/screens/login/bloc/login_bloc.dart';
import 'package:massar/app/screens/login/view/login_screen.dart';

import 'helpers/app_test_helpers.dart';

void main() {
  late FakeAuthRepository repo;
  late AppBloc appBloc;

  setUpAll(loadAppFonts);

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    await locator.reset();
    repo = FakeAuthRepository();
    locator.registerFactory<LoginBloc>(() => LoginBloc(authRepository: repo));
    locator.registerFactory<GoogleSignInBloc>(() => GoogleSignInBloc(
        authRepository: repo, google: FakeGoogleSignInClient()));
  });

  tearDown(() async {
    await locator.reset();
  });

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 600));
  }

  /// Opens the login screen on top of a "previous screen", like the app does.
  Future<void> openLogin(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    appBloc = AppBloc(repo);
    addTearDown(appBloc.close);

    await tester.pumpWidget(
      BlocProvider<AppBloc>.value(
        value: appBloc,
        child: Sizer(
          builder: (_, __, ___) => MaterialApp(
            theme: getApplicationTheme(),
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                    ),
                    child: const Text('previous screen'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('previous screen'));
    await settle(tester);
    expect(find.byType(LoginScreen), findsOneWidget);
  }

  Future<void> fillAndSubmit(WidgetTester tester,
      {String email = 'qa@example.com', String password = 'secret'}) async {
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), email);
    await tester.enterText(fields.at(1), password);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
    await tester.pump();
  }

  testWidgets('empty fields show a message and never call the API',
      (tester) async {
    await openLogin(tester);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
    await settle(tester);

    expect(find.text('Please enter your phone number or email, and password'), findsOneWidget);
    expect(repo.loginCalls, isEmpty);
  });

  testWidgets('shows a spinner while logging in and blocks double taps',
      (tester) async {
    final gate = Completer<(String, AuthUser)>();
    repo.onLogin = (_, __) => gate.future;
    await openLogin(tester);

    await fillAndSubmit(tester);
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // The button is disabled while loading: a second tap is ignored.
    await tester.tap(find.byType(ElevatedButton).first, warnIfMissed: false);
    await tester.pump();
    expect(repo.loginCalls, hasLength(1));

    gate.complete(('t', AuthUser(id: 1, name: 'n', email: 'qa@example.com')));
    await settle(tester);
  });

  testWidgets('a rejected login shows the server message and stays on screen',
      (tester) async {
    repo.onLogin = (_, __) async => throw Exception('Invalid credentials');
    await openLogin(tester);

    await fillAndSubmit(tester, password: 'wrong');
    await settle(tester);

    expect(find.text('Invalid credentials'), findsOneWidget);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(appBloc.state, isNot(isA<IsLoggedIn>()));
  });

  testWidgets(
      'a successful login returns to the previous screen, logged in and saved',
      (tester) async {
    await openLogin(tester);

    await fillAndSubmit(tester);
    await settle(tester);

    expect(find.byType(LoginScreen), findsNothing,
        reason: 'goes back to where the user came from');
    expect(find.text('previous screen'), findsOneWidget);
    expect(appBloc.state, isA<IsLoggedIn>());
    expect(await secureStorage.getToken(), 'token-123');
  });
}
