import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:massar/app/core/bloc/app_bloc.dart';
import 'package:massar/app/core/bloc/app_state.dart';
import 'package:massar/app/core/di.dart';
import 'package:massar/app/core/network/dio_service.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/resource/theme_manager.dart';
import 'package:massar/app/core/secure_storage/secure_storage.dart';
import 'package:massar/app/core/config/app_config.dart';
import 'package:massar/app/screens/edit_profile/bloc/edit_profile_bloc.dart';
import 'package:massar/app/screens/google_sign_in/bloc/google_sign_in_bloc.dart';
import 'package:massar/app/screens/login/bloc/login_bloc.dart';
import 'package:massar/app/screens/login/view/login_screen.dart';
import 'package:massar/app/screens/otp/bloc/otp_bloc.dart';
import 'package:massar/app/screens/otp/view/otp_screen.dart';
import 'package:massar/app/screens/profile_setup/view/profile_setup_screen.dart';
import 'package:massar/app/screens/sign_up/bloc/sign_up_bloc.dart';
import 'package:massar/app/screens/sign_up/view/sign_up_screen.dart';

import 'helpers/app_test_helpers.dart';

void main() {
  late FakeAuthRepository repo;
  late AppBloc appBloc;
  late DateTime fakeNow;
  late FakeGoogleSignInClient google;

  setUpAll(loadAppFonts);

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    await locator.reset();

    fakeNow = DateTime(2026, 10, 31, 12, 0, 0);
    repo = FakeAuthRepository();

    google = FakeGoogleSignInClient();
    AppConfig.debugShowGoogleSignIn = true;

    locator.registerFactory<LoginBloc>(() => LoginBloc(authRepository: repo));
    locator.registerFactory<GoogleSignInBloc>(
        () => GoogleSignInBloc(authRepository: repo, google: google));
    locator.registerFactory<SignUpBloc>(() => SignUpBloc(authRepository: repo));
    locator.registerFactory<EditProfileBloc>(() =>
        EditProfileBloc(authRepository: repo, photoPicker: FakePhotoPicker()));
    locator.registerFactoryParam<OtpBloc, String, void>(
      (phone, _) => OtpBloc(
        authRepository: repo,
        phone: phone,
        now: () => fakeNow,
      ),
    );
  });

  tearDown(() async {
    AppConfig.debugShowGoogleSignIn = null;
    await locator.reset();
  });

  /// Pumps fixed frames: the code screen's 1-second timer never "settles".
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 600));
  }

  /// Shows a "previous screen" with a button that opens [screen] on top,
  /// like the app does when a guest taps Login.
  Future<void> openFromPreviousScreen(WidgetTester tester, Widget screen) async {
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
                      MaterialPageRoute(builder: (_) => screen),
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
  }

  final signUpLink = find.textContaining("Don't have an account?", findRichText: true);
  final loginLink = find.textContaining('Already have an account?', findRichText: true);

  /// Fills the login form, or the sign-up form (which has a third field,
  /// "confirm password", typed as [confirm] or, by default, the same).
  Future<void> typeCredentials(WidgetTester tester,
      {required String identifier,
      required String password,
      String? confirm}) async {
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), identifier);
    await tester.enterText(fields.at(1), password);
    if (fields.evaluate().length > 2) {
      await tester.enterText(fields.at(2), confirm ?? password);
    }
    await tester.pump();
  }

  ApiException unconfirmed() => const ApiException(
        'Please confirm your phone number first.',
        statusCode: 403,
        data: {
          'status': false,
          'message': 'Please confirm your phone number first.',
          'data': {'requires_verification': true, 'phone': '963981174823'},
        },
      );

  // ------------------------------------------------------------------ login

  group('login screen', () {
    testWidgets('asks for a phone number OR an email and offers sign up',
        (tester) async {
      await openFromPreviousScreen(tester, const LoginScreen());

      expect(find.text('Phone number or email'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(signUpLink, findsOneWidget);
    });

    testWidgets('"Sign up" opens the sign-up screen', (tester) async {
      await openFromPreviousScreen(tester, const LoginScreen());

      await tester.tap(signUpLink);
      await settle(tester);

      expect(find.byType(SignUpScreen), findsOneWidget);
      expect(find.text('Create account'), findsOneWidget);
    });

    testWidgets('a phone number is sent to the API as typed', (tester) async {
      await openFromPreviousScreen(tester, const LoginScreen());

      await typeCredentials(tester, identifier: '0981174823', password: 'secret1');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
      await settle(tester);

      expect(repo.loginCalls.single.identifier, '0981174823');
    });

    testWidgets('a number with no account shows the message', (tester) async {
      repo.onLogin = (_, __) async => throw const ApiException(
          'No account found with this number',
          statusCode: 404);
      await openFromPreviousScreen(tester, const LoginScreen());

      await typeCredentials(tester, identifier: '0981174823', password: 'secret1');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
      await settle(tester);

      expect(find.text('No account found with this number'), findsOneWidget);
      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets(
        'an unconfirmed number goes to the code screen and a new code is sent',
        (tester) async {
      repo.onLogin = (_, __) async => throw unconfirmed();
      await openFromPreviousScreen(tester, const LoginScreen());

      await typeCredentials(tester, identifier: '0981174823', password: 'secret1');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Login'));
      await settle(tester);
      await settle(tester);

      expect(find.byType(OtpScreen), findsOneWidget);
      expect(find.text('+963 981 174 823'), findsOneWidget);
      expect(repo.resendCalls, ['963981174823'],
          reason: 'no code was on its way yet, so one is requested');
    });
  });

  // ---------------------------------------------------------------- sign up

  group('sign-up screen', () {
    testWidgets('a short password is refused on the spot', (tester) async {
      await openFromPreviousScreen(tester, const SignUpScreen());

      await typeCredentials(tester, identifier: '0981174823', password: '123');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Sign up'));
      await settle(tester);

      expect(find.text('Password must be at least 6 characters'), findsOneWidget);
      expect(repo.registerPhoneCalls, isEmpty);
    });

    testWidgets('a phone number leads to the code screen (not logged in yet)',
        (tester) async {
      await openFromPreviousScreen(tester, const SignUpScreen());

      await typeCredentials(tester, identifier: '0981174823', password: 'secret1');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Sign up'));
      await settle(tester);
      await settle(tester);

      expect(find.byType(OtpScreen), findsOneWidget);
      expect(find.text('Verify number'), findsOneWidget);
      expect(find.text('+963 981 174 823'), findsOneWidget);
      expect(find.text('Code valid for 1:00'), findsOneWidget);
      expect(appBloc.state, isNot(isA<IsLoggedIn>()));
      expect(repo.resendCalls, isEmpty, reason: 'the sign-up already sent it');
    });

    testWidgets('a different confirmation is refused on the spot', (tester) async {
      await openFromPreviousScreen(tester, const SignUpScreen());

      await typeCredentials(tester,
          identifier: '0981174823', password: 'secret1', confirm: 'secret2');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Sign up'));
      await settle(tester);

      expect(find.text('The passwords do not match'), findsOneWidget);
      expect(repo.registerPhoneCalls, isEmpty);
      expect(find.byType(OtpScreen), findsNothing);
    });

    testWidgets('an email is refused and points to Google', (tester) async {
      await openFromPreviousScreen(tester, const SignUpScreen());

      await typeCredentials(
          tester, identifier: 'jane@example.com', password: 'secret1');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Sign up'));
      await settle(tester);

      expect(find.text('To sign up with an email, use "Continue with Google".'),
          findsOneWidget);
      expect(find.byType(OtpScreen), findsNothing);
      expect(repo.registerPhoneCalls, isEmpty);
    });

    testWidgets('an already-registered number shows the message',
        (tester) async {
      repo.onRegisterPhone = (_, __) async => throw const ApiException(
          'This number is already registered. Please log in.');
      await openFromPreviousScreen(tester, const SignUpScreen());

      await typeCredentials(tester, identifier: '0981174823', password: 'secret1');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Sign up'));
      await settle(tester);

      expect(find.text('This number is already registered. Please log in.'),
          findsOneWidget);
      expect(find.byType(OtpScreen), findsNothing);
    });

    testWidgets('the "Login" link goes back to the login screen',
        (tester) async {
      await openFromPreviousScreen(tester, const LoginScreen());
      await tester.tap(signUpLink);
      await settle(tester);

      await tester.tap(loginLink);
      await settle(tester);

      expect(find.byType(SignUpScreen), findsNothing);
      expect(find.byType(LoginScreen), findsOneWidget);
    });
  });

  // ------------------------------------------------------------------ Google

  group('Continue with Google', () {
    final googleButton = find.byKey(const Key('google-sign-in'));

    testWidgets('a new account signs in, then picks a name and photo',
        (tester) async {
      await openFromPreviousScreen(tester, const LoginScreen());
      await tester.ensureVisible(googleButton);
      await tester.tap(googleButton);
      await settle(tester);
      await settle(tester);

      expect(repo.googleCalls, ['google-id-token']);
      expect(await secureStorage.getToken(), 'token-google');
      expect(find.byType(OtpScreen), findsNothing, reason: 'Google needs no code');
      expect(find.byType(ProfileSetupScreen), findsOneWidget);

      await tester.tap(find.widgetWithText(ElevatedButton, 'Continue'));
      await settle(tester);
      await settle(tester);

      expect(find.byType(LoginScreen), findsNothing);
      expect(find.text('previous screen'), findsOneWidget);
      expect(appBloc.state, isA<IsLoggedIn>());
    });

    testWidgets('an existing account goes straight in', (tester) async {
      repo.onGoogle = (_) async =>
          ('token-google', testUser(email: 'jane@gmail.com'), false);
      await openFromPreviousScreen(tester, const LoginScreen());
      await tester.ensureVisible(googleButton);
      await tester.tap(googleButton);
      await settle(tester);
      await settle(tester);

      expect(find.byType(ProfileSetupScreen), findsNothing);
      expect(find.byType(LoginScreen), findsNothing);
      expect(appBloc.state, isA<IsLoggedIn>());
    });

    testWidgets('it is offered on the sign-up screen too, and closes it',
        (tester) async {
      repo.onGoogle = (_) async =>
          ('token-google', testUser(email: 'jane@gmail.com'), false);
      await openFromPreviousScreen(tester, const SignUpScreen());
      await tester.ensureVisible(googleButton);
      await tester.tap(googleButton);
      await settle(tester);
      await settle(tester);

      expect(find.byType(SignUpScreen), findsNothing);
      expect(appBloc.state, isA<IsLoggedIn>());
    });

    testWidgets('closing Google\'s account picker changes nothing',
        (tester) async {
      google.next = null;
      await openFromPreviousScreen(tester, const LoginScreen());
      await tester.ensureVisible(googleButton);
      await tester.tap(googleButton);
      await settle(tester);

      expect(repo.googleCalls, isEmpty);
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text('Google sign-in failed. Please try again.'), findsNothing);
    });

    testWidgets('a refused sign-in shows the message', (tester) async {
      repo.onGoogle = (_) async =>
          throw const ApiException('Google sign-in failed. Please try again.',
              statusCode: 401);
      await openFromPreviousScreen(tester, const LoginScreen());
      await tester.ensureVisible(googleButton);
      await tester.tap(googleButton);
      await settle(tester);

      expect(find.text('Google sign-in failed. Please try again.'), findsOneWidget);
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(await secureStorage.getToken(), isNull);
    });

    testWidgets('without a Google client ID the button is hidden',
        (tester) async {
      AppConfig.debugShowGoogleSignIn = false;
      await openFromPreviousScreen(tester, const LoginScreen());

      expect(googleButton, findsNothing);
    });
  });

  // ------------------------------------------------------------- code screen

  group('code screen', () {
    Future<void> openCodeScreen(WidgetTester tester) => openFromPreviousScreen(
          tester,
          const OtpScreen(phone: '963981174823', expiresIn: 60),
        );

    testWidgets('counts down the 60 seconds', (tester) async {
      await openCodeScreen(tester);
      expect(find.text('Code valid for 1:00'), findsOneWidget);

      fakeNow = fakeNow.add(const Duration(seconds: 30));
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Code valid for 0:30'), findsOneWidget);
    });

    testWidgets('only accepts digits, at most 6', (tester) async {
      await openCodeScreen(tester);

      await tester.enterText(find.byType(TextField), 'ab12cd34567');
      await tester.pump();

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller!.text, '123456');
    });

    testWidgets('"Resend code" is locked until the code expires', (tester) async {
      await openCodeScreen(tester);

      expect(find.text('Resend code in 1:00'), findsOneWidget);
      await tester.tap(find.textContaining('Resend code'));
      await tester.pump();

      expect(repo.resendCalls, isEmpty);
      expect(find.text('The code has expired'), findsNothing);
    });

    testWidgets('after 60 seconds it says so and "Resend code" works',
        (tester) async {
      await openCodeScreen(tester);

      fakeNow = fakeNow.add(const Duration(seconds: 61));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('The code has expired'), findsOneWidget);

      await tester.tap(find.text('Resend code'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(repo.resendCalls, ['963981174823']);
      expect(find.text('The code has expired'), findsNothing);
      expect(find.text('Code valid for 1:00'), findsOneWidget,
          reason: 'a fresh 60 seconds start');
    });

    testWidgets(
        'a 5-minute code: "Resend code" is locked for 60 seconds, then works '
        'while the code is still valid', (tester) async {
      await openFromPreviousScreen(
        tester,
        const OtpScreen(phone: '963981174823', expiresIn: 300),
      );
      expect(find.text('Code valid for 5:00'), findsOneWidget);

      fakeNow = fakeNow.add(const Duration(seconds: 30));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.textContaining('Resend code'));
      await tester.pump();
      expect(repo.resendCalls, isEmpty, reason: 'still inside the 60 s cooldown');

      fakeNow = fakeNow.add(const Duration(seconds: 31));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('The code has expired'), findsNothing);
      expect(find.text('Code valid for 3:59'), findsOneWidget);

      await tester.tap(find.text('Resend code'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(repo.resendCalls, ['963981174823']);
    });

    testWidgets('a wrong code shows the message and stays on the screen',
        (tester) async {
      repo.onVerify = (_, __) async =>
          throw const ApiException('The code is incorrect.', statusCode: 422);
      await openCodeScreen(tester);

      // The sixth digit sends the code by itself.
      await tester.enterText(find.byType(TextField), '000000');
      await settle(tester);

      expect(repo.verifyCalls.single.code, '000000');
      expect(find.text('The code is incorrect.'), findsOneWidget);
      expect(find.byType(OtpScreen), findsOneWidget);
      expect(appBloc.state, isNot(isA<IsLoggedIn>()));

      // Verify sends it again; editing a digit clears the message.
      await tester.tap(find.widgetWithText(ElevatedButton, 'Verify'));
      await settle(tester);
      expect(repo.verifyCalls, hasLength(2));

      await tester.enterText(find.byType(TextField), '00000');
      await settle(tester);
      expect(find.text('The code is incorrect.'), findsNothing);
    });

    testWidgets('five digits are not sent; the sixth sends them once',
        (tester) async {
      await openCodeScreen(tester);

      await tester.enterText(find.byType(TextField), '48291');
      await settle(tester);
      expect(repo.verifyCalls, isEmpty);

      await tester.enterText(find.byType(TextField), '482913');
      await settle(tester);
      expect(repo.verifyCalls, hasLength(1));
    });

    testWidgets('the six boxes show the digits typed so far', (tester) async {
      await openCodeScreen(tester);

      await tester.enterText(find.byType(TextField), '482');
      await tester.pump();

      for (final digit in ['4', '8', '2']) {
        expect(find.text(digit), findsOneWidget);
      }
      expect(find.text('9'), findsNothing);
    });

    testWidgets('an incomplete code is refused without calling the API',
        (tester) async {
      await openCodeScreen(tester);

      await tester.enterText(find.byType(TextField), '123');
      await tester.tap(find.widgetWithText(ElevatedButton, 'Verify'));
      await settle(tester);

      expect(find.text('Enter the 6-digit code'), findsOneWidget);
      expect(repo.verifyCalls, isEmpty);
    });

    testWidgets('the right code logs in and returns to the previous screen',
        (tester) async {
      await openCodeScreen(tester);

      await tester.enterText(find.byType(TextField), '482913');
      await settle(tester);

      expect(repo.verifyCalls.single, (phone: '963981174823', code: '482913'));
      expect(find.byType(OtpScreen), findsNothing);
      expect(find.text('previous screen'), findsOneWidget);
      expect(appBloc.state, isA<IsLoggedIn>());
      expect(await secureStorage.getToken(), 'token-phone');
    });
  });

  // -------------------------------------------------------------- full chain

  testWidgets(
      'previous screen -> login -> sign up -> code -> back to the previous screen, logged in',
      (tester) async {
    await openFromPreviousScreen(tester, const LoginScreen());

    await tester.tap(signUpLink);
    await settle(tester);

    await typeCredentials(tester, identifier: '0981174823', password: 'secret1');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Sign up'));
    await settle(tester);
    await settle(tester);
    expect(find.byType(OtpScreen), findsOneWidget);

    await tester.enterText(find.byType(TextField), '482913');
    await settle(tester);
    await settle(tester);
    await settle(tester);

    expect(find.byType(OtpScreen), findsNothing);
    expect(find.byType(SignUpScreen), findsNothing);
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.text('previous screen'), findsOneWidget,
        reason: 'all three auth screens close and the user is where they were');
    expect(appBloc.state, isA<IsLoggedIn>());
  });
}
