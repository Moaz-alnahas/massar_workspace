import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:massar/app/core/bloc/app_bloc.dart';
import 'package:massar/app/core/di.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/resource/theme_manager.dart';
import 'package:massar/app/screens/google_sign_in/bloc/google_sign_in_bloc.dart';
import 'package:massar/app/screens/login/bloc/login_bloc.dart';
import 'package:massar/app/screens/login/view/login_screen.dart';
import 'package:massar/app/screens/sign_up/bloc/sign_up_bloc.dart';
import 'package:massar/app/screens/sign_up/view/sign_up_screen.dart';
import 'package:massar/app/core/widget/app_frame.dart';

import 'helpers/app_test_helpers.dart';

void main() {
  late FakeAuthRepository repo;

  setUpAll(loadAppFonts);

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    await locator.reset();
    repo = FakeAuthRepository();
    locator.registerFactory<LoginBloc>(() => LoginBloc(authRepository: repo));
    locator.registerFactory<GoogleSignInBloc>(() => GoogleSignInBloc(
        authRepository: repo, google: FakeGoogleSignInClient()));
    locator.registerFactory<SignUpBloc>(() => SignUpBloc(authRepository: repo));
  });

  tearDown(() async {
    await locator.reset();
  });

  /// The app wired like main.dart: Sizer outside, AppFrame in the builder.
  Future<void> pumpAt(WidgetTester tester, Size window, Widget home) async {
    tester.view.physicalSize = window;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final appBloc = AppBloc(repo);
    addTearDown(appBloc.close);

    await tester.pumpWidget(
      BlocProvider<AppBloc>.value(
        value: appBloc,
        child: Sizer(
          builder: (_, __, ___) => MaterialApp(
            theme: getApplicationTheme(),
            builder: (context, child) => AppFrame(child: child!),
            home: home,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  group('wide window (laptop)', () {
    const laptop = Size(1400, 900);

    testWidgets('the app is a centred column no wider than MAX_APP_WIDTH',
        (tester) async {
      late Size seen;
      await pumpAt(
        tester,
        laptop,
        Builder(builder: (context) {
          seen = MediaQuery.sizeOf(context);
          return const Scaffold(body: SizedBox.expand(key: Key('page')));
        }),
      );

      final rect = tester.getRect(find.byKey(const Key('page')));
      expect(rect.width, MAX_APP_WIDTH);
      expect(rect.height, laptop.height);
      expect(rect.left, (laptop.width - MAX_APP_WIDTH) / 2);
      // Dialogs, sheets and snackbars size themselves from this.
      expect(seen.width, MAX_APP_WIDTH);
    });

    testWidgets('.h scales from the column, not from the whole window',
        (tester) async {
      await pumpAt(tester, laptop, const Scaffold());

      expect(SizeUtils.width, MAX_APP_WIDTH);
      expect(100.h, closeTo(100 * MAX_APP_WIDTH / DESIGN_WIDTH_REFERENCE, 0.001));
    });

    testWidgets('login screen builds with no overflow', (tester) async {
      await pumpAt(tester, laptop, const LoginScreen());

      expect(tester.takeException(), isNull);
      expect(find.text('Login to Massar'), findsOneWidget);
      expect(tester.getRect(find.byType(LoginScreen)).width, MAX_APP_WIDTH);
    });

    testWidgets('sign-up screen builds with no overflow', (tester) async {
      await pumpAt(tester, laptop, const SignUpScreen());

      expect(tester.takeException(), isNull);
      expect(find.text('Create account'), findsOneWidget);
    });
  });

  group('phone-sized window', () {
    testWidgets('is not framed and still scales from its own width',
        (tester) async {
      const phone = Size(360, 800);
      await pumpAt(
        tester,
        phone,
        const Scaffold(body: SizedBox.expand(key: Key('page'))),
      );

      final rect = tester.getRect(find.byKey(const Key('page')));
      expect(rect.left, 0);
      expect(rect.width, phone.width);
      expect(SizeUtils.width, phone.width);
    });

    testWidgets('a window exactly MAX_APP_WIDTH wide is not framed',
        (tester) async {
      await pumpAt(
        tester,
        const Size(MAX_APP_WIDTH, 800),
        const Scaffold(body: SizedBox.expand(key: Key('page'))),
      );

      expect(tester.getRect(find.byKey(const Key('page'))).left, 0);
    });
  });
}
