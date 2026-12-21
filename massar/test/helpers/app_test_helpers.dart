
import 'package:massar/app/core/resource/font_manager.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:massar/app/core/media/photo_picker.dart';
import 'package:massar/app/core/auth/auth_repository.dart';
import 'package:massar/app/core/auth/auth_service.dart';
import 'package:massar/app/core/auth/auth_user.dart';
import 'package:massar/app/core/auth/google_sign_in_client.dart';
import 'package:massar/app/core/auth/otp_challenge.dart';
import 'package:massar/app/core/network/dio_service.dart';

AuthUser testUser({String? email = 'qa@example.com', String? phone}) =>
    AuthUser(id: 4, name: 'QA Test User', email: email, phone: phone);

class FakeAuthRepository extends AuthRepository {
  FakeAuthRepository() : super(service: AuthService(DioService(Dio())));

  final List<({String identifier, String password})> loginCalls = [];
  final List<String> googleCalls = [];
  final List<({String phone, String password})> registerPhoneCalls = [];
  final List<({String phone, String code})> verifyCalls = [];
  final List<String> resendCalls = [];

  Future<(String, AuthUser)> Function(String identifier, String password)
      onLogin = (_, __) async => ('token-123', testUser());

  Future<(String, AuthUser, bool)> Function(String idToken) onGoogle =
      (_) async => ('token-google', testUser(email: 'jane@gmail.com'), true);

  Future<OtpChallenge> Function(String phone, String password)
      onRegisterPhone = (phone, _) async => OtpChallenge(
            phone: '963981174823',
            expiresIn: 60,
          );

  Future<(String, AuthUser)> Function(String phone, String code) onVerify =
      (phone, _) async => (
            'token-phone',
            testUser(email: null, phone: '963981174823'),
          );

  Future<OtpChallenge> Function(String phone) onResend =
      (phone) async => OtpChallenge(phone: phone, expiresIn: 60);

  @override
  Future<(String token, AuthUser user)> login(
      String identifier, String password) async {
    loginCalls.add((identifier: identifier, password: password));
    return onLogin(identifier, password);
  }

  @override
  Future<(String, AuthUser, bool)> loginWithGoogle(String idToken) async {
    googleCalls.add(idToken);
    return onGoogle(idToken);
  }

  @override
  Future<OtpChallenge> registerWithPhone(String phone, String password) async {
    registerPhoneCalls.add((phone: phone, password: password));
    return onRegisterPhone(phone, password);
  }

  @override
  Future<(String token, AuthUser user)> verifyOtp(
      String phone, String code) async {
    verifyCalls.add((phone: phone, code: code));
    return onVerify(phone, code);
  }

  @override
  Future<OtpChallenge> resendOtp(String phone) async {
    resendCalls.add(phone);
    return onResend(phone);
  }

  final List<String> updateNameCalls = [];
  final List<({String oldPassword, String newPassword, String confirmation})>
      changePasswordCalls = [];

  Future<AuthUser> Function(String name) onUpdateName =
      (name) async => AuthUser(id: 4, name: name, email: 'qa@example.com');

  Future<void> Function(String oldPassword, String newPassword) onChangePassword =
      (_, __) async {};

  @override
  Future<AuthUser> updateName(String name) async {
    updateNameCalls.add(name);
    return onUpdateName(name);
  }

  final List<({String name, PickedPhoto photo})> updateWithPhotoCalls = [];

  Future<AuthUser> Function(String name, PickedPhoto photo) onUpdateWithPhoto =
      (name, photo) async => AuthUser(
            id: 4,
            name: name,
            email: 'qa@example.com',
            profileImage: '/storage/profiles/test.jpg',
          );

  @override
  Future<AuthUser> updateNameAndPhoto(String name, PickedPhoto photo) async {
    updateWithPhotoCalls.add((name: name, photo: photo));
    return onUpdateWithPhoto(name, photo);
  }

  @override
  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
    required String confirmation,
  }) async {
    changePasswordCalls.add((
      oldPassword: oldPassword,
      newPassword: newPassword,
      confirmation: confirmation,
    ));
    return onChangePassword(oldPassword, newPassword);
  }

  final List<PickedPhoto> uploadAvatarCalls = [];
  int deleteAvatarCalls = 0;

  Future<AuthUser> Function(PickedPhoto photo) onUploadAvatar =
      (photo) async => AuthUser(
            id: 4,
            name: 'QA Test User',
            email: 'qa@example.com',
            profileImage: '/storage/profiles/new.jpg',
          );

  Future<AuthUser> Function() onDeleteAvatar = () async =>
      AuthUser(id: 4, name: 'QA Test User', email: 'qa@example.com');

  @override
  Future<AuthUser> uploadAvatar(PickedPhoto photo) async {
    uploadAvatarCalls.add(photo);
    return onUploadAvatar(photo);
  }

  @override
  Future<AuthUser> deleteAvatar() async {
    deleteAvatarCalls++;
    return onDeleteAvatar();
  }

  final List<String> deleteAccountCalls = [];

  Future<void> Function(String password) onDeleteAccount = (_) async {};

  @override
  Future<void> deleteAccount(String password) async {
    deleteAccountCalls.add(password);
    return onDeleteAccount(password);
  }

  @override
  Future<void> logout() async {}
}

/// A photo chooser that answers with [next] (or throws, like a denied
/// permission) and remembers what it was asked for.
class FakePhotoPicker implements PhotoPicker {
  PickedPhoto? next = PickedPhoto(
    bytes: Uint8List.fromList([1, 2, 3]),
    filename: 'me.jpg',
  );
  bool throws = false;
  bool cameraAvailable = true;
  final List<PhotoSource> requests = [];

  @override
  bool get supportsCamera => cameraAvailable;

  @override
  Future<PickedPhoto?> pick(PhotoSource source) async {
    requests.add(source);
    if (throws) throw Exception('permission denied');
    return next;
  }
}

/// Widget tests would otherwise render with the placeholder "Ahem" font,
/// whose glyphs are far wider than the app's real font and cause fake
/// overflows. Loading the real one makes layout checks representative.
Future<void> loadAppFonts() async {
  final loader = FontLoader(FontConstants.fontFamily);
  for (final file in [
    'Light',
    'Regular',
    'Medium',
    'SemiBold',
    'Bold',
  ]) {
    loader.addFont(rootBundle.load('assets/fonts/IBMPlexSansArabic-$file.ttf'));
  }
  await loader.load();
}

/// Google's account picker, answered by [next] (null = the person closed it).
class FakeGoogleSignInClient extends GoogleSignInClient {
  String? next = 'google-id-token';
  int calls = 0;

  @override
  Future<String?> idToken() async {
    calls++;
    return next;
  }
}
