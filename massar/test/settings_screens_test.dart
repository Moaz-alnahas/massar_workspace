import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:massar/app/core/bloc/app_bloc.dart';
import 'package:massar/app/core/bloc/app_event.dart';
import 'package:massar/app/core/di.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/network/dio_service.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/resource/theme_manager.dart';
import 'package:massar/app/core/secure_storage/secure_storage.dart';
import 'package:massar/app/core/settings/settings_bloc.dart';
import 'package:massar/app/core/settings/settings_state.dart';
import 'package:massar/app/screens/change_password/bloc/change_password_bloc.dart';
import 'package:massar/app/screens/change_password/view/change_password_screen.dart';
import 'package:massar/app/screens/edit_profile/bloc/edit_profile_bloc.dart';
import 'package:massar/app/screens/edit_profile/view/edit_profile_screen.dart';
import 'package:massar/app/screens/google_sign_in/bloc/google_sign_in_bloc.dart';
import 'package:massar/app/screens/login/bloc/login_bloc.dart';
import 'package:massar/app/screens/login/view/login_screen.dart';
import 'package:massar/app/screens/profile/bloc/profile_bloc.dart';
import 'package:massar/app/screens/profile/view/profile_page.dart';
import 'package:massar/app/screens/sign_up/bloc/sign_up_bloc.dart';
import 'package:massar/app/screens/sign_up/view/sign_up_screen.dart';
import 'package:massar/app/core/widget/app_switch.dart';
import 'package:massar/app/screens/profile_photo/bloc/profile_photo_bloc.dart';

import 'helpers/app_test_helpers.dart';

void main() {
  const en = AppStrings('en');
  const ar = AppStrings('ar');

  late FakeAuthRepository repo;
  late AppBloc appBloc;
  late SettingsBloc settingsBloc;

  setUpAll(loadAppFonts);

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    await locator.reset();
    repo = FakeAuthRepository();

    locator.registerFactory<LoginBloc>(() => LoginBloc(authRepository: repo));
    locator.registerFactory<GoogleSignInBloc>(() => GoogleSignInBloc(
        authRepository: repo, google: FakeGoogleSignInClient()));
    locator.registerFactory<SignUpBloc>(() => SignUpBloc(authRepository: repo));
    locator.registerFactory<EditProfileBloc>(
        () => EditProfileBloc(authRepository: repo));
    locator.registerFactory<ChangePasswordBloc>(
        () => ChangePasswordBloc(authRepository: repo));
    locator.registerFactory<ProfileBloc>(() => ProfileBloc());
    locator.registerFactory<ProfilePhotoBloc>(() =>
        ProfilePhotoBloc(authRepository: repo, photoPicker: FakePhotoPicker()));
  });

  tearDown(() async {
    await locator.reset();
  });

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 600));
  }

  /// The app as `main.dart` builds it: settings + app blocs above a
  /// MaterialApp that follows the chosen mode and language.
  Future<void> pumpApp(
    WidgetTester tester, {
    required Widget home,
    SettingsState settings = const SettingsState(),
    bool loggedIn = true,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    appBloc = AppBloc(repo);
    addTearDown(appBloc.close);
    settingsBloc = SettingsBloc(initial: settings);
    addTearDown(settingsBloc.close);

    if (loggedIn) {
      await secureStorage.saveSession('tok', testUser());
      appBloc.add(LoginRequested());
    }

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AppBloc>.value(value: appBloc),
          BlocProvider<SettingsBloc>.value(value: settingsBloc),
        ],
        child: Sizer(
          builder: (_, __, ___) => BlocBuilder<SettingsBloc, SettingsState>(
            builder: (context, state) => MaterialApp(
              theme: getApplicationTheme(brightness: Brightness.light),
              darkTheme: getApplicationTheme(brightness: Brightness.dark),
              themeMode: state.themeMode,
              locale: state.locale,
              supportedLocales: const [Locale('en'), Locale('ar')],
              localizationsDelegates: const [
                AppStrings.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              home: home,
            ),
          ),
        ),
      ),
    );
    await settle(tester);
  }

  Brightness brightnessOf(WidgetTester tester) =>
      Theme.of(tester.element(find.byType(Scaffold).first)).brightness;

  AppColors colorsOf(WidgetTester tester) =>
      tester.element(find.byType(Scaffold).first).appColors;

  // ----------------------------------------------------------- the Profile tab

  group('Profile tab - signed in', () {
    testWidgets('shows the saved name and every row', (tester) async {
      await pumpApp(tester, home: const ProfilePage());

      expect(find.text('QA Test User'), findsOneWidget);
      expect(find.text(en.editProfile), findsOneWidget);
      expect(find.text(en.changeLanguage), findsOneWidget);
      expect(find.text(en.darkMode), findsOneWidget);
      expect(find.text(en.changePassword), findsOneWidget);
      expect(find.text('English'), findsOneWidget,
          reason: 'the row shows the current language');
    });

    testWidgets('starts dark, and the switch turns light mode on and off',
        (tester) async {
      await pumpApp(tester, home: const ProfilePage());
      expect(brightnessOf(tester), Brightness.dark);
      expect(colorsOf(tester).screen, AppColors.dark.screen);
      expect(tester.widget<AppSwitch>(find.byType(AppSwitch)).value, isTrue);

      await tester.tap(find.byType(AppSwitch));
      await settle(tester);

      expect(brightnessOf(tester), Brightness.light);
      expect(colorsOf(tester).screen, AppColors.light.screen);
      expect(tester.widget<AppSwitch>(find.byType(AppSwitch)).value, isFalse);
      expect(await secureStorage.getThemeMode(), 'light');

      await tester.tap(find.byType(AppSwitch));
      await settle(tester);
      expect(brightnessOf(tester), Brightness.dark);
      expect(await secureStorage.getThemeMode(), 'dark');
    });

    testWidgets('tapping the row itself also toggles the mode', (tester) async {
      await pumpApp(tester, home: const ProfilePage());

      await tester.tap(find.text(en.darkMode));
      await settle(tester);

      expect(brightnessOf(tester), Brightness.light);
    });

    testWidgets('opens light when light was the saved choice', (tester) async {
      await pumpApp(tester,
          home: const ProfilePage(),
          settings: const SettingsState(themeMode: ThemeMode.light));

      expect(brightnessOf(tester), Brightness.light);
      expect(tester.widget<AppSwitch>(find.byType(AppSwitch)).value, isFalse);
    });

    testWidgets('the language sheet lists both languages with the current ticked',
        (tester) async {
      await pumpApp(tester, home: const ProfilePage());

      await tester.tap(find.text(en.changeLanguage));
      await settle(tester);

      expect(find.text(en.chooseLanguage), findsOneWidget);
      expect(find.text('العربية'), findsOneWidget);
      expect(
          find.descendant(
              of: find.byType(BottomSheet),
              matching: find.byIcon(Icons.check_rounded)),
          findsOneWidget,
          reason: 'the dark-mode switch behind the sheet has its own check');
    });

    testWidgets('choosing Arabic switches the whole screen to Arabic and RTL',
        (tester) async {
      await pumpApp(tester, home: const ProfilePage());
      expect(Directionality.of(tester.element(find.byType(Scaffold).first)),
          TextDirection.ltr);

      await tester.tap(find.text(en.changeLanguage));
      await settle(tester);
      await tester.tap(find.text('العربية'));
      await settle(tester);

      expect(find.text(ar.changeLanguage), findsOneWidget);
      expect(find.text(ar.editProfile), findsOneWidget);
      expect(find.text(ar.darkMode), findsOneWidget);
      expect(find.text(ar.logout), findsOneWidget);
      expect(find.text(en.changeLanguage), findsNothing);
      expect(Directionality.of(tester.element(find.byType(Scaffold).first)),
          TextDirection.rtl);
      expect(await secureStorage.getLanguage(), 'ar');
      expect(tester.takeException(), isNull);
    });

    testWidgets('and back to English', (tester) async {
      await pumpApp(tester,
          home: const ProfilePage(),
          settings: const SettingsState(languageCode: 'ar'));

      await tester.tap(find.text(ar.changeLanguage));
      await settle(tester);
      await tester.tap(find.text('English'));
      await settle(tester);

      expect(find.text(en.changeLanguage), findsOneWidget);
      expect(await secureStorage.getLanguage(), 'en');
    });
  });

  group('Profile tab - guest', () {
    testWidgets('language and mode are available, account items are not',
        (tester) async {
      await pumpApp(tester, home: const ProfilePage(), loggedIn: false);

      expect(find.text(en.loginToViewProfile), findsOneWidget);
      expect(find.text(en.changeLanguage), findsOneWidget);
      expect(find.text(en.darkMode), findsOneWidget);
      expect(find.text(en.editProfile), findsNothing);
      expect(find.text(en.changePassword), findsNothing);
    });

    testWidgets('a guest can switch to light mode and Arabic', (tester) async {
      await pumpApp(tester, home: const ProfilePage(), loggedIn: false);

      await tester.tap(find.byType(AppSwitch));
      await settle(tester);
      expect(brightnessOf(tester), Brightness.light);

      await tester.tap(find.text(en.changeLanguage));
      await settle(tester);
      await tester.tap(find.text('العربية'));
      await settle(tester);

      expect(find.text(ar.loginToViewProfile), findsOneWidget);
    });
  });

  // ------------------------------------------------------------------ edit name

  group('Edit name', () {
    Future<void> openEdit(WidgetTester tester) async {
      await pumpApp(tester, home: const ProfilePage());
      await tester.tap(find.text(en.editProfile));
      await settle(tester);
      expect(find.byType(EditProfileScreen), findsOneWidget);
    }

    testWidgets('starts with the current name', (tester) async {
      await openEdit(tester);

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller!.text, 'QA Test User');
    });

    testWidgets('saving changes the name on the Profile tab at once',
        (tester) async {
      await openEdit(tester);

      await tester.enterText(find.byType(TextField), '  Moaz Alnahas ');
      await tester.tap(find.widgetWithText(ElevatedButton, en.save));
      await settle(tester);
      await settle(tester);

      expect(repo.updateNameCalls.single, 'Moaz Alnahas');
      expect(find.byType(EditProfileScreen), findsNothing);
      expect(find.text('Moaz Alnahas'), findsOneWidget,
          reason: 'the header shows the new name');
      expect(find.text(en.nameUpdated), findsOneWidget);
    });

    testWidgets('an empty name shows the message and stays', (tester) async {
      await openEdit(tester);

      await tester.enterText(find.byType(TextField), '');
      await tester.tap(find.widgetWithText(ElevatedButton, en.save));
      await settle(tester);

      expect(find.text('Please enter your name'), findsOneWidget);
      expect(find.byType(EditProfileScreen), findsOneWidget);
      expect(repo.updateNameCalls, isEmpty);
    });

    testWidgets('a taken name shows the server\'s message', (tester) async {
      repo.onUpdateName = (_) async => throw const ApiException(
            'Validation failed',
            statusCode: 422,
            data: {
              'data': {
                'name': ['The name has already been taken.'],
              },
            },
          );
      await openEdit(tester);

      await tester.enterText(find.byType(TextField), 'Taken');
      await tester.tap(find.widgetWithText(ElevatedButton, en.save));
      await settle(tester);

      expect(find.text('The name has already been taken.'), findsOneWidget);
      expect(find.byType(EditProfileScreen), findsOneWidget);
    });

    testWidgets('the same error is shown in Arabic when the app is Arabic',
        (tester) async {
      repo.onUpdateName = (_) async => throw const ApiException(
            'Validation failed',
            statusCode: 422,
            data: {
              'data': {
                'name': ['The name has already been taken.'],
              },
            },
          );
      await pumpApp(tester,
          home: const ProfilePage(),
          settings: const SettingsState(languageCode: 'ar'));
      await tester.tap(find.text(ar.editProfile));
      await settle(tester);

      await tester.enterText(find.byType(TextField), 'Taken');
      await tester.tap(find.widgetWithText(ElevatedButton, ar.save));
      await settle(tester);

      expect(find.text(ar.message('The name has already been taken.')),
          findsOneWidget);
    });

    testWidgets('a spinner shows while saving and a second tap is ignored',
        (tester) async {
      final gate = Future<void>.delayed(const Duration(seconds: 2));
      repo.onUpdateName = (name) async {
        await gate;
        return testUser();
      };
      await openEdit(tester);

      await tester.enterText(find.byType(TextField), 'Moaz');
      await tester.tap(find.widgetWithText(ElevatedButton, en.save));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.tap(find.byType(ElevatedButton), warnIfMissed: false);
      await tester.pump();
      expect(repo.updateNameCalls, hasLength(1));

      await tester.pump(const Duration(seconds: 3));
      await settle(tester);
    });
  });

  // ------------------------------------------------------------ change password

  group('Change password', () {
    Future<void> openChange(WidgetTester tester) async {
      await pumpApp(tester, home: const ProfilePage());
      await tester.tap(find.text(en.changePassword));
      await settle(tester);
      expect(find.byType(ChangePasswordScreen), findsOneWidget);
    }

    Future<void> fill(WidgetTester tester,
        {String current = 'old-pass',
        String next = 'new-pass-1',
        String confirm = 'new-pass-1'}) async {
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), current);
      await tester.enterText(fields.at(1), next);
      await tester.enterText(fields.at(2), confirm);
      await tester.tap(find.widgetWithText(ElevatedButton, en.save));
      await settle(tester);
    }

    testWidgets('has three hidden password fields', (tester) async {
      await openChange(tester);

      final fields =
          tester.widgetList<TextField>(find.byType(TextField)).toList();
      expect(fields, hasLength(3));
      expect(fields.every((f) => f.obscureText), isTrue);
    });

    testWidgets('success: back on the Profile tab with a confirmation',
        (tester) async {
      await openChange(tester);

      await fill(tester);
      await settle(tester);

      expect(repo.changePasswordCalls.single,
          (oldPassword: 'old-pass', newPassword: 'new-pass-1', confirmation: 'new-pass-1'));
      expect(find.byType(ChangePasswordScreen), findsNothing);
      expect(find.text(en.passwordChanged), findsOneWidget);
    });

    testWidgets('a mismatch is caught before any request', (tester) async {
      await openChange(tester);

      await fill(tester, confirm: 'different');

      expect(find.text('The new passwords do not match'), findsOneWidget);
      expect(repo.changePasswordCalls, isEmpty);
      expect(find.byType(ChangePasswordScreen), findsOneWidget);
    });

    testWidgets('a wrong current password shows the server message',
        (tester) async {
      repo.onChangePassword = (_, __) async => throw const ApiException(
          'Current password is incorrect',
          statusCode: 400);
      await openChange(tester);

      await fill(tester, current: 'wrong');

      expect(find.text('Current password is incorrect'), findsOneWidget);
      expect(find.byType(ChangePasswordScreen), findsOneWidget);
    });

    testWidgets('the wrong-password message is Arabic in Arabic', (tester) async {
      repo.onChangePassword = (_, __) async => throw const ApiException(
          'Current password is incorrect',
          statusCode: 400);
      await pumpApp(tester,
          home: const ProfilePage(),
          settings: const SettingsState(languageCode: 'ar'));
      await tester.tap(find.text(ar.changePassword));
      await settle(tester);

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'wrong');
      await tester.enterText(fields.at(1), 'new-pass-1');
      await tester.enterText(fields.at(2), 'new-pass-1');
      await tester.tap(find.widgetWithText(ElevatedButton, ar.save));
      await settle(tester);

      expect(find.text(ar.message('Current password is incorrect')),
          findsOneWidget);
    });
  });

  // ------------------------------------------- layout in both modes / languages

  group('layout', () {
    for (final lang in ['en', 'ar']) {
      for (final mode in [ThemeMode.dark, ThemeMode.light]) {
        testWidgets('login, sign-up and settings screens fit: $lang / ${mode.name}',
            (tester) async {
          final settings = SettingsState(themeMode: mode, languageCode: lang);

          for (final screen in <Widget>[
            const LoginScreen(),
            const SignUpScreen(),
            const EditProfileScreen(initialName: 'QA'),
            const ChangePasswordScreen(),
            const ProfilePage(),
          ]) {
            await pumpApp(tester, home: screen, settings: settings);

            expect(tester.takeException(), isNull,
                reason: '${screen.runtimeType} overflowed in $lang/${mode.name}');
          }
        });
      }
    }

    testWidgets('the long Arabic login title stays on one line', (tester) async {
      await pumpApp(tester,
          home: const LoginScreen(),
          settings: const SettingsState(languageCode: 'ar'),
          loggedIn: false);

      // getRect applies the FittedBox scaling; getSize would not.
      final title = tester.getRect(find.text(ar.loginTitle));
      final screenWidth = tester.view.physicalSize.width / tester.view.devicePixelRatio;

      expect(title.width, lessThan(screenWidth));
      expect(tester.takeException(), isNull);
    });

    testWidgets('text fields follow the language direction', (tester) async {
      await pumpApp(tester,
          home: const LoginScreen(),
          settings: const SettingsState(languageCode: 'ar'),
          loggedIn: false);

      final field = find.byType(TextField).first;
      expect(Directionality.of(tester.element(field)), TextDirection.rtl);
    });
  });

  // ------------------------------------------------------------ the palettes

  group('colours', () {
    double luminance(Color c) => c.computeLuminance();
    double contrast(Color a, Color b) {
      final l1 = luminance(a), l2 = luminance(b);
      final hi = l1 > l2 ? l1 : l2, lo = l1 > l2 ? l2 : l1;
      return (hi + 0.05) / (lo + 0.05);
    }

    for (final entry in {'dark': AppColors.dark, 'light': AppColors.light}.entries) {
      final c = entry.value;
      test('${entry.key}: text is readable on what it sits on (WCAG AA)', () {
        expect(contrast(c.onScreen, c.screen), greaterThanOrEqualTo(4.5));
        expect(contrast(c.onCard, c.card), greaterThanOrEqualTo(4.5));
        expect(contrast(c.onSheet, c.sheet), greaterThanOrEqualTo(4.5));
        expect(contrast(c.onField, c.field), greaterThanOrEqualTo(4.5));
        expect(contrast(c.onButton, c.button), greaterThanOrEqualTo(4.5));
      });

      test('${entry.key}: secondary text and highlights are legible', () {
        expect(contrast(c.muted, c.screen), greaterThanOrEqualTo(4.0));
        expect(contrast(c.muted, c.card), greaterThanOrEqualTo(4.0));
        expect(contrast(c.muted, c.sheet), greaterThanOrEqualTo(2.5),
            reason: 'grey captions on the sheet (dark keeps its original grey)');
        expect(contrast(c.muted, c.field), greaterThanOrEqualTo(2.5),
            reason: 'placeholder hints in text fields (dark keeps its original grey)');
        expect(contrast(c.accent, c.card), greaterThanOrEqualTo(3.0));
      });
    }

    test('dark mode is dark everywhere, forms included', () {
      for (final surface in [
        AppColors.dark.screen,
        AppColors.dark.card,
        AppColors.dark.sheet,
        AppColors.dark.field,
      ]) {
        expect(surface.computeLuminance(), lessThan(0.05));
      }
    });

    testWidgets('a MaterialApp with no AppColors falls back to dark',
        (tester) async {
      late AppColors seen;
      await tester.pumpWidget(MaterialApp(
        home: Builder(builder: (context) {
          seen = context.appColors;
          return const SizedBox();
        }),
      ));

      expect(seen.screen, AppColors.dark.screen);
    });
  });
}
