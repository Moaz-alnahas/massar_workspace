import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:massar/app/core/auth/auth_user.dart';
import 'package:massar/app/core/bloc/app_bloc.dart';
import 'package:massar/app/core/bloc/app_event.dart';
import 'package:massar/app/core/bloc/app_state.dart';
import 'package:massar/app/core/di.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/media/photo_picker.dart';
import 'package:massar/app/core/network/dio_service.dart';
import 'package:massar/app/core/network/local_host.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/resource/theme_manager.dart';
import 'package:massar/app/core/secure_storage/secure_storage.dart';
import 'package:massar/app/core/settings/settings_bloc.dart';
import 'package:massar/app/core/settings/settings_state.dart';
import 'package:massar/app/screens/edit_profile/bloc/edit_profile_bloc.dart';
import 'package:massar/app/screens/otp/bloc/otp_bloc.dart';
import 'package:massar/app/screens/otp/view/otp_screen.dart';
import 'package:massar/app/screens/profile/bloc/profile_bloc.dart';
import 'package:massar/app/screens/profile/bloc/profile_state.dart';
import 'package:massar/app/screens/profile/view/profile_page.dart';
import 'package:massar/app/screens/profile_setup/view/profile_setup_screen.dart';
import 'package:massar/app/screens/profile_photo/bloc/profile_photo_bloc.dart';

import 'helpers/app_test_helpers.dart';

/// A real (tiny) PNG: a picked photo is drawn, so fake bytes would throw.
Future<Uint8List> _png() async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(
    const ui.Rect.fromLTWH(0, 0, 4, 4),
    ui.Paint()..color = const ui.Color(0xFFCC3333),
  );
  final image = await recorder.endRecording().toImage(4, 4);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

void main() {
  late FakeAuthRepository repo;
  late FakePhotoPicker picker;
  late AppBloc appBloc;
  late DateTime fakeNow;

  setUpAll(loadAppFonts);

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    await locator.reset();

    fakeNow = DateTime(2026, 11, 20, 12);
    repo = FakeAuthRepository();
    picker = FakePhotoPicker();

    locator.registerFactory<EditProfileBloc>(
        () => EditProfileBloc(authRepository: repo, photoPicker: picker));
    locator.registerFactory<ProfileBloc>(() => ProfileBloc());
    locator.registerFactory<ProfilePhotoBloc>(() =>
        ProfilePhotoBloc(authRepository: repo, photoPicker: FakePhotoPicker()));
    locator.registerFactoryParam<OtpBloc, String, void>((phone, _) =>
        OtpBloc(authRepository: repo, phone: phone, now: () => fakeNow));
  });

  tearDown(() async {
    await locator.reset();
  });

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 600));
  }

  /// The app as main.dart builds it, showing [home] on top of a "previous
  /// screen" so that popping can be seen.
  Future<void> pumpScreen(
    WidgetTester tester,
    Widget screen, {
    SettingsState settings = const SettingsState(),
    Size size = const Size(1080, 2400),
    double pixelRatio = 3.0,
    bool open = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = pixelRatio;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    appBloc = AppBloc(repo);
    addTearDown(appBloc.close);
    final settingsBloc = SettingsBloc(initial: settings);
    addTearDown(settingsBloc.close);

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
              home: Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: TextButton(
                      onPressed: () => Navigator.of(context)
                          .push(MaterialPageRoute(builder: (_) => screen)),
                      child: const Text('previous screen'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (open) {
      await tester.tap(find.text('previous screen'));
      await settle(tester);
    }
  }

  final nameField = find.byType(TextField);
  final continueButton = find.widgetWithText(ElevatedButton, 'Continue');

  Future<void> choosePhotoFromGallery(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.camera_alt_rounded));
    await settle(tester);
    await tester.tap(find.text('Choose from gallery'));
    await settle(tester);
  }

  // ------------------------------------------------------------ profile setup

  group('Complete your profile', () {
    testWidgets('asks for a name and a photo, both empty for a phone account',
        (tester) async {
      await secureStorage.saveSession(
          'tok', AuthUser(id: 4, name: 'user_963981174823', phone: '963981174823'));
      await pumpScreen(tester, const ProfileSetupScreen());

      expect(find.text('Complete your profile'), findsOneWidget);
      expect(find.text('Add a photo'), findsOneWidget);
      expect(find.text('Optional'), findsOneWidget);
      expect(tester.widget<TextField>(nameField).controller!.text, isEmpty,
          reason: 'the stand-in "user_..." name is not offered as a name');
    });

    testWidgets('an email account is offered the name made from its address',
        (tester) async {
      await secureStorage.saveSession('tok', testUser());
      await pumpScreen(tester, const ProfileSetupScreen());

      expect(tester.widget<TextField>(nameField).controller!.text, 'QA Test User');
    });

    testWidgets('a name is required', (tester) async {
      await pumpScreen(tester, const ProfileSetupScreen());

      await tester.tap(continueButton);
      await settle(tester);

      expect(find.text('Please enter your name'), findsOneWidget);
      expect(repo.updateNameCalls, isEmpty);
      expect(find.byType(ProfileSetupScreen), findsOneWidget);
    });

    testWidgets('a name alone is enough: saved, then the screen closes with true',
        (tester) async {
      await secureStorage.saveSession('tok', testUser());
      await pumpScreen(tester, const ProfileSetupScreen());

      await tester.enterText(nameField, 'Moaz');
      await tester.tap(continueButton);
      await settle(tester);

      expect(repo.updateNameCalls.single, 'Moaz');
      expect(repo.updateWithPhotoCalls, isEmpty);
      expect(find.byType(ProfileSetupScreen), findsNothing);
      expect(find.text('previous screen'), findsOneWidget);
    });

    testWidgets('picking a photo shows it and offers to change or remove it',
        (tester) async {
      final bytes = (await tester.runAsync(_png))!;
      picker.next = PickedPhoto(bytes: bytes, filename: 'me.png');
      await pumpScreen(tester, const ProfileSetupScreen());

      await choosePhotoFromGallery(tester);

      expect(picker.requests, [PhotoSource.gallery]);
      expect(find.text('Change photo'), findsOneWidget);
      expect(find.text('Optional'), findsNothing);
      expect(
        tester.widget<CircleAvatar>(find.byType(CircleAvatar)).backgroundImage,
        isA<MemoryImage>(),
      );

      // Remove it again.
      await tester.tap(find.byIcon(Icons.camera_alt_rounded));
      await settle(tester);
      await tester.tap(find.text('Remove photo'));
      await settle(tester);

      expect(find.text('Add a photo'), findsOneWidget);
      expect(
        tester.widget<CircleAvatar>(find.byType(CircleAvatar)).backgroundImage,
        isNull,
      );
    });

    testWidgets('name and photo are saved together', (tester) async {
      final bytes = (await tester.runAsync(_png))!;
      picker.next = PickedPhoto(bytes: bytes, filename: 'me.png');
      await secureStorage.saveSession('tok', testUser());
      await pumpScreen(tester, const ProfileSetupScreen());

      await choosePhotoFromGallery(tester);
      await tester.enterText(nameField, 'Moaz');
      await tester.tap(continueButton);
      await settle(tester);

      expect(repo.updateWithPhotoCalls.single.name, 'Moaz');
      expect(repo.updateWithPhotoCalls.single.photo.filename, 'me.png');
      expect(find.byType(ProfileSetupScreen), findsNothing);
    });

    testWidgets('the camera is only offered where the device has one',
        (tester) async {
      picker.cameraAvailable = false;
      await pumpScreen(tester, const ProfileSetupScreen());
      await tester.tap(find.byIcon(Icons.camera_alt_rounded));
      await settle(tester);

      expect(find.text('Choose from gallery'), findsOneWidget);
      expect(find.text('Take a photo'), findsNothing);
      expect(find.text('Remove photo'), findsNothing, reason: 'no photo yet');
    });

    testWidgets('on a phone the camera is offered too', (tester) async {
      final bytes = (await tester.runAsync(_png))!;
      picker.next = PickedPhoto(bytes: bytes, filename: 'shot.png');
      await pumpScreen(tester, const ProfileSetupScreen());
      await tester.tap(find.byIcon(Icons.camera_alt_rounded));
      await settle(tester);

      await tester.tap(find.text('Take a photo'));
      await settle(tester);

      expect(picker.requests, [PhotoSource.camera]);
    });

    testWidgets('a photo the server refuses shows why and keeps the screen',
        (tester) async {
      final bytes = (await tester.runAsync(_png))!;
      picker.next = PickedPhoto(bytes: bytes, filename: 'me.png');
      repo.onUpdateWithPhoto = (_, __) async => throw const ApiException(
            'Validation failed',
            statusCode: 422,
            data: {
              'status': false,
              'message': 'Validation failed',
              'data': {
                'image': ['The image field must not be greater than 2048 kilobytes.'],
              },
            },
          );
      await pumpScreen(tester, const ProfileSetupScreen());

      await choosePhotoFromGallery(tester);
      await tester.enterText(nameField, 'Moaz');
      await tester.tap(continueButton);
      await settle(tester);

      expect(find.text('The image field must not be greater than 2048 kilobytes.'),
          findsOneWidget);
      expect(find.byType(ProfileSetupScreen), findsOneWidget);
    });

    testWidgets('a chooser that fails shows a message instead of crashing',
        (tester) async {
      picker.throws = true;
      await pumpScreen(tester, const ProfileSetupScreen());

      await choosePhotoFromGallery(tester);

      expect(find.text('Could not open the photo'), findsOneWidget);
    });

    testWidgets('the back arrow leaves the step for later, saving nothing',
        (tester) async {
      await pumpScreen(tester, const ProfileSetupScreen());

      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_outlined));
      await settle(tester);

      expect(find.byType(ProfileSetupScreen), findsNothing);
      expect(repo.updateNameCalls, isEmpty);
      expect(repo.updateWithPhotoCalls, isEmpty);
    });

    testWidgets('in Arabic: translated, right-to-left, and the error too',
        (tester) async {
      await pumpScreen(tester, const ProfileSetupScreen(),
          settings: const SettingsState(languageCode: 'ar'));

      expect(find.text('أكمل ملفك الشخصي'), findsOneWidget);
      expect(find.text('إضافة صورة'), findsOneWidget);
      expect(find.text('اختياري'), findsOneWidget);
      expect(Directionality.of(tester.element(find.byType(TextField))),
          TextDirection.rtl);

      await tester.tap(find.widgetWithText(ElevatedButton, 'متابعة'));
      await settle(tester);

      expect(find.text('الرجاء إدخال اسمك'), findsOneWidget);
    });
  });

  // --------------------------------------------------------- layouts, 4 ways

  group('layout (no overflow) on a small phone', () {
    for (final language in ['en', 'ar']) {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        final label = '$language / ${mode.name}';

        testWidgets('profile step: $label', (tester) async {
          await pumpScreen(
            tester,
            const ProfileSetupScreen(),
            settings: SettingsState(languageCode: language, themeMode: mode),
            size: const Size(320 * 2, 568 * 2),
            pixelRatio: 2.0,
          );

          expect(tester.takeException(), isNull);
        });

        testWidgets('code screen: $label', (tester) async {
          await pumpScreen(
            tester,
            const OtpScreen(phone: '963981174823', expiresIn: 300),
            settings: SettingsState(languageCode: language, themeMode: mode),
            size: const Size(320 * 2, 568 * 2),
            pixelRatio: 2.0,
          );

          expect(tester.takeException(), isNull);
        });
      }
    }
  });

  // --------------------------------------------------------------- code screen

  group('code screen design', () {
    testWidgets('six boxes, the number in a pill, and the timer chip',
        (tester) async {
      await pumpScreen(
          tester, const OtpScreen(phone: '963981174823', expiresIn: 300));

      expect(find.byIcon(Icons.mark_chat_read_outlined), findsOneWidget);
      expect(find.text('+963 981 174 823'), findsOneWidget);
      expect(find.text('Code valid for 5:00'), findsOneWidget);
      expect(find.text('Resend code in 1:00'), findsOneWidget);
      // One text field receives the typing; the boxes only show it.
      expect(find.byType(TextField), findsOneWidget);
      expect(
          find.byWidgetPredicate((w) =>
              w is AnimatedContainer && w.constraints?.maxHeight == 60.h),
          findsNWidgets(6));
    });

    testWidgets('the boxes keep left-to-right digit order in Arabic',
        (tester) async {
      await pumpScreen(
        tester,
        const OtpScreen(phone: '963981174823'),
        settings: const SettingsState(languageCode: 'ar'),
      );

      await tester.enterText(find.byType(TextField), '12');
      await tester.pump();

      final one = tester.getCenter(find.text('1'));
      final two = tester.getCenter(find.text('2'));
      expect(one.dx, lessThan(two.dx));
    });

    testWidgets('a new account must name itself before the app signs it in',
        (tester) async {
      repo.onVerify = (_, __) async => (
            'token-phone',
            AuthUser(id: 9, name: 'user_963981174823', phone: '963981174823'),
          );
      await pumpScreen(tester, const OtpScreen(phone: '963981174823'));

      await tester.enterText(find.byType(TextField), '482913');
      await settle(tester);
      await settle(tester);

      expect(find.byType(OtpScreen), findsNothing,
          reason: 'it has handed over to the profile step');
      expect(find.byType(ProfileSetupScreen), findsOneWidget);
      expect(appBloc.state, isNot(isA<IsLoggedIn>()));

      await tester.enterText(nameField, 'Moaz');
      await tester.tap(continueButton);
      await settle(tester);
      await settle(tester);

      expect(find.byType(ProfileSetupScreen), findsNothing);
      expect(find.text('previous screen'), findsOneWidget);
      expect(appBloc.state, isA<IsLoggedIn>());
    });

    testWidgets('leaving the profile step with the arrow still signs in',
        (tester) async {
      repo.onVerify = (_, __) async => (
            'token-phone',
            AuthUser(id: 9, name: 'user_963981174823', phone: '963981174823'),
          );
      await pumpScreen(tester, const OtpScreen(phone: '963981174823'));

      await tester.enterText(find.byType(TextField), '482913');
      await settle(tester);
      await settle(tester);
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new_outlined));
      await settle(tester);
      await settle(tester);

      expect(find.byType(ProfileSetupScreen), findsNothing);
      expect(find.text('previous screen'), findsOneWidget);
      expect(appBloc.state, isA<IsLoggedIn>());
      expect(await secureStorage.getToken(), 'token-phone');
    });

    testWidgets('an account that already has a name goes straight in',
        (tester) async {
      await pumpScreen(tester, const OtpScreen(phone: '963981174823'));

      await tester.enterText(find.byType(TextField), '482913');
      await settle(tester);
      await settle(tester);

      expect(find.byType(ProfileSetupScreen), findsNothing);
      expect(find.text('previous screen'), findsOneWidget);
      expect(appBloc.state, isA<IsLoggedIn>());
    });
  });

  // ---------------------------------------------------------------- Profile tab

  group('Profile tab photo', () {
    Future<CircleAvatar> avatarFor(WidgetTester tester, AuthUser user) async {
      await secureStorage.saveSession('tok', user);
      await pumpScreen(tester, const ProfilePage(), open: false);
      appBloc.add(LoginRequested());
      await settle(tester);
      await tester.tap(find.text('previous screen'));
      await settle(tester);

      return tester.widget<CircleAvatar>(find.byType(CircleAvatar).first);
    }

    testWidgets('an uploaded photo is loaded from the server', (tester) async {
      final avatar = await avatarFor(
        tester,
        AuthUser(
            id: 4,
            name: 'Moaz',
            email: 'a@b.c',
            profileImage: '/storage/profiles/me.jpg'),
      );

      final image = avatar.foregroundImage as NetworkImage;
      expect(image.url, '${getBaseUrl()}/storage/profiles/me.jpg');
    });

    testWidgets('a Google avatar (a full URL) is used as it is', (tester) async {
      final avatar = await avatarFor(
        tester,
        AuthUser(
            id: 4,
            name: 'Moaz',
            email: 'a@b.c',
            profileImage: 'https://lh3.googleusercontent.com/a/photo'),
      );

      expect((avatar.foregroundImage as NetworkImage).url,
          'https://lh3.googleusercontent.com/a/photo');
    });

    testWidgets('without a photo the initial is shown', (tester) async {
      final avatar =
          await avatarFor(tester, AuthUser(id: 4, name: 'Moaz', email: 'a@b.c'));

      expect(avatar.foregroundImage, isNull);
      expect(find.text('M'), findsOneWidget);
    });

    testWidgets('the tab picks up the new name and photo after signing in',
        (tester) async {
      // Starts signed out with an empty profile, like the app does...
      await pumpScreen(tester, const ProfilePage(), open: false);
      await tester.tap(find.text('previous screen'));
      await settle(tester);
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await settle(tester);

      final profile =
          tester.element(find.byType(ProfileView)).read<ProfileBloc>();
      expect(profile.state.user, isNull,
          reason: 'nobody is signed in yet, so the page holds no user');

      // ...then the profile step saves the user and the app signs in.
      await secureStorage.saveSession(
        'tok',
        AuthUser(
            id: 4,
            name: 'Moaz',
            email: 'a@b.c',
            profileImage: '/storage/profiles/me.jpg'),
      );
      appBloc.add(LoginRequested());
      await settle(tester);

      expect(find.text('Moaz'), findsOneWidget);
      final avatar = tester.widget<CircleAvatar>(find.byType(CircleAvatar).first);
      expect((avatar.foregroundImage as NetworkImage).url,
          '${getBaseUrl()}/storage/profiles/me.jpg');
    });
  });

  group('ProfileState', () {
    test('imageUrl is null without a photo and the API value with one', () {
      expect(const ProfileState().imageUrl, isNull);
      expect(ProfileState(user: AuthUser(id: 1, name: 'A')).imageUrl, isNull);
      expect(
        ProfileState(user: AuthUser(id: 1, name: 'A', profileImage: '')).imageUrl,
        isNull,
      );
      expect(
        ProfileState(
                user: AuthUser(id: 1, name: 'A', profileImage: '/storage/x.jpg'))
            .imageUrl,
        '/storage/x.jpg',
      );
    });

    test('a new photo is a different state, so the header redraws', () {
      final before = ProfileState(user: AuthUser(id: 1, name: 'A'));
      final after =
          ProfileState(user: AuthUser(id: 1, name: 'A', profileImage: '/x.jpg'));

      expect(before == after, isFalse);
    });

    test('placeholder names are recognised in one place', () {
      expect(AuthUser(id: 1, name: 'user_963981174823').hasPlaceholderName, isTrue);
      expect(AuthUser(id: 1, name: 'Moaz').hasPlaceholderName, isFalse);
      expect(
        ProfileState(user: AuthUser(id: 1, name: 'user_963981174823')).editableName,
        isEmpty,
      );
    });
  });
}
