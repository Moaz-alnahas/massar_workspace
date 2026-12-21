import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/bloc/app_bloc.dart';
import 'package:massar/app/core/bloc/app_event.dart';
import 'package:massar/app/core/bloc/app_state.dart';
import 'package:massar/app/core/di.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/network/dio_service.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/resource/theme_manager.dart';
import 'package:massar/app/core/secure_storage/secure_storage.dart';
import 'package:massar/app/core/settings/settings_bloc.dart';
import 'package:massar/app/core/settings/settings_state.dart';
import 'package:massar/app/screens/delete_account/bloc/delete_account_bloc.dart';
import 'package:massar/app/screens/delete_account/bloc/delete_account_event.dart';
import 'package:massar/app/screens/delete_account/view/delete_account_screen.dart';
import 'package:massar/app/screens/profile/bloc/profile_bloc.dart';
import 'package:massar/app/screens/profile/view/profile_page.dart';
import 'package:massar/app/screens/profile_photo/bloc/profile_photo_bloc.dart';

import 'helpers/app_test_helpers.dart';

Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 600));
}

void main() {
  late FakeAuthRepository repo;

  setUpAll(loadAppFonts);

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    await locator.reset();
    repo = FakeAuthRepository();
    locator.registerFactory<DeleteAccountBloc>(() => DeleteAccountBloc(authRepository: repo));
    locator.registerFactory<ProfileBloc>(() => ProfileBloc());
    locator.registerFactory<ProfilePhotoBloc>(() =>
        ProfilePhotoBloc(authRepository: repo, photoPicker: FakePhotoPicker()));
  });

  tearDown(() async => locator.reset());

  // ------------------------------------------------------------------- bloc

  group('DeleteAccountBloc', () {
    late DeleteAccountBloc bloc;

    setUp(() => bloc = DeleteAccountBloc(authRepository: repo));
    tearDown(() => bloc.close());

    Future<void> submit(String password) async {
      bloc.add(DeleteAccountSubmittedEvent(password));
      await bloc.stream.firstWhere((s) => !s.status.isInProgress);
    }

    test('an empty password is refused without calling the API', () async {
      await submit('');

      expect(bloc.state.status, NetworkStatus.failure);
      expect(bloc.state.errorMessage, 'Please enter your password');
      expect(repo.deleteAccountCalls, isEmpty);
    });

    test('the right password deletes the account and clears the saved session', () async {
      await secureStorage.saveSession('tok', testUser());

      await submit('secret123');

      expect(repo.deleteAccountCalls, ['secret123']);
      expect(bloc.state.status, NetworkStatus.success);
      expect(await secureStorage.getToken(), isNull);
      expect(await secureStorage.getUser(), isNull);
      expect(await secureStorage.getLoggedIn(), isFalse);
    });

    test('a wrong password keeps the account and the session', () async {
      repo.onDeleteAccount = (_) async => throw const ApiException(
            'Current password is incorrect',
            statusCode: 400,
          );
      await secureStorage.saveSession('tok', testUser());

      await submit('nope');

      expect(bloc.state.status, NetworkStatus.failure);
      expect(bloc.state.errorMessage, 'Current password is incorrect');
      expect(await secureStorage.getToken(), 'tok', reason: 'nothing was deleted');
    });

    test('a connection problem shows the friendly message and keeps the session', () async {
      repo.onDeleteAccount = (_) async => throw const ApiException(NetworkMessages.noConnection);
      await secureStorage.saveSession('tok', testUser());

      await submit('secret123');

      expect(bloc.state.errorMessage, NetworkMessages.noConnection);
      expect(await secureStorage.getToken(), 'tok');
    });

    test('a second tap while deleting is ignored', () async {
      repo.onDeleteAccount = (_) async {
        await Future<void>.delayed(const Duration(milliseconds: 30));
      };

      bloc.add(const DeleteAccountSubmittedEvent('secret123'));
      bloc.add(const DeleteAccountSubmittedEvent('secret123'));
      await bloc.stream.firstWhere((s) => s.status.isSuccess);

      expect(repo.deleteAccountCalls, hasLength(1));
    });
  });

  // ----------------------------------------------------------------- screens

  late AppBloc appBloc;

  Future<void> pumpApp(
    WidgetTester tester,
    Widget home, {
    SettingsState settings = const SettingsState(),
    bool loggedIn = true,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    appBloc = AppBloc(repo);
    addTearDown(appBloc.close);
    final settingsBloc = SettingsBloc(initial: settings);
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
          builder: (_, __, ___) => MaterialApp(
            theme: getApplicationTheme(brightness: Brightness.light),
            darkTheme: getApplicationTheme(brightness: Brightness.dark),
            themeMode: settings.themeMode,
            locale: settings.locale,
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
    );
    await settle(tester);
  }

  Future<void> openFromPrevious(WidgetTester tester, Widget screen,
      {SettingsState settings = const SettingsState()}) async {
    await pumpApp(
      tester,
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen)),
              child: const Text('previous screen'),
            ),
          ),
        ),
      ),
      settings: settings,
    );
    await tester.tap(find.text('previous screen'));
    await settle(tester);
  }

  final passwordField = find.byType(TextField);
  final deleteButton = find.widgetWithText(ElevatedButton, 'Delete my account');

  group('Delete account screen', () {
    testWidgets('warns what is lost and asks for the password', (tester) async {
      await openFromPrevious(tester, const DeleteAccountScreen());

      expect(find.text('Delete account'), findsOneWidget);
      expect(find.textContaining('cannot be undone'), findsOneWidget);
      expect(passwordField, findsOneWidget);
      expect(deleteButton, findsOneWidget);
    });

    testWidgets('the button has the warning colour (a destructive action)', (tester) async {
      await openFromPrevious(tester, const DeleteAccountScreen());

      final style = tester.widget<ElevatedButton>(deleteButton).style!;
      final context = tester.element(deleteButton);
      expect(style.backgroundColor!.resolve({}), context.appColors.error);
    });

    testWidgets('an empty password is refused and nothing is asked twice', (tester) async {
      await openFromPrevious(tester, const DeleteAccountScreen());

      await tester.tap(deleteButton);
      await settle(tester);

      expect(find.text('Please enter your password'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing, reason: 'no confirmation for an empty form');
      expect(repo.deleteAccountCalls, isEmpty);
    });

    testWidgets('cancelling the final question deletes nothing', (tester) async {
      await openFromPrevious(tester, const DeleteAccountScreen());
      await tester.enterText(passwordField, 'secret123');

      await tester.tap(deleteButton);
      await settle(tester);
      expect(find.byType(AlertDialog), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await settle(tester);

      expect(repo.deleteAccountCalls, isEmpty);
      expect(find.byType(DeleteAccountScreen), findsOneWidget);
    });

    testWidgets('confirming deletes, signs out and returns', (tester) async {
      await openFromPrevious(tester, const DeleteAccountScreen());
      await tester.enterText(passwordField, 'secret123');

      await tester.tap(deleteButton);
      await settle(tester);
      await tester.tap(find.widgetWithText(TextButton, 'Delete'));
      await settle(tester);
      await settle(tester);

      expect(repo.deleteAccountCalls, ['secret123']);
      expect(find.byType(DeleteAccountScreen), findsNothing);
      expect(find.text('Your account has been deleted'), findsOneWidget);
      expect(appBloc.state, isA<IsNotLoggedIn>());
      expect(await secureStorage.getToken(), isNull);
    });

    testWidgets('a wrong password shows the message and keeps the screen', (tester) async {
      repo.onDeleteAccount = (_) async =>
          throw const ApiException('Current password is incorrect', statusCode: 400);
      await openFromPrevious(tester, const DeleteAccountScreen());
      await tester.enterText(passwordField, 'nope');

      await tester.tap(deleteButton);
      await settle(tester);
      await tester.tap(find.widgetWithText(TextButton, 'Delete'));
      await settle(tester);

      expect(find.text('Current password is incorrect'), findsOneWidget);
      expect(find.byType(DeleteAccountScreen), findsOneWidget);
      expect(appBloc.state, isA<IsLoggedIn>());
    });

    testWidgets('in Arabic: translated and right-to-left', (tester) async {
      await openFromPrevious(tester, const DeleteAccountScreen(),
          settings: const SettingsState(languageCode: 'ar'));

      expect(find.text('حذف الحساب'), findsOneWidget);
      expect(find.widgetWithText(ElevatedButton, 'حذف حسابي'), findsOneWidget);
      expect(Directionality.of(tester.element(passwordField)), TextDirection.rtl);

      await tester.tap(find.widgetWithText(ElevatedButton, 'حذف حسابي'));
      await settle(tester);
      expect(find.text('الرجاء إدخال كلمة المرور'), findsOneWidget);
    });

    for (final language in ['en', 'ar']) {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        testWidgets('layout on a small phone: $language / ${mode.name}', (tester) async {
          tester.view.physicalSize = const Size(640, 1136);
          tester.view.devicePixelRatio = 2.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await openFromPrevious(
            tester,
            const DeleteAccountScreen(),
            settings: SettingsState(languageCode: language, themeMode: mode),
          );

          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  group('Profile tab', () {
    testWidgets('has a Delete account row that opens the screen', (tester) async {
      await pumpApp(tester, const ProfilePage());

      await tester.scrollUntilVisible(find.text('Delete account'), 200);
      await tester.tap(find.text('Delete account'));
      await settle(tester);

      expect(find.byType(DeleteAccountScreen), findsOneWidget);
    });

    testWidgets('a guest has no such row (there is no account)', (tester) async {
      await pumpApp(tester, const ProfilePage(), loggedIn: false);

      expect(find.text('Delete account'), findsNothing);
    });
  });
}
