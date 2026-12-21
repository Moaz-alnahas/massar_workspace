// auth_service.dart
import 'package:dio/dio.dart';
import 'package:massar/app/core/auth/auth_user.dart';
import 'package:massar/app/core/auth/otp_challenge.dart';
import 'package:massar/app/core/media/photo_picker.dart';
import 'package:massar/app/core/network/dio_service.dart';

/// Someone typing "name@mail.com" is using email; anything else is treated
/// as a phone number. (Phone numbers never contain "@".)
bool isEmailIdentifier(String value) => value.contains('@');

class AuthService {
  final DioService dioService;

  AuthService(this.dioService);

  /// Log in with an email address (anywhere) or a phone number (Syria).
  Future<(String token, AuthUser user)> login(
      String identifier, String password) async {
    final id = identifier.trim();

    final response = isEmailIdentifier(id)
        ? await dioService.post('/api/auth/login', {
            'email': id,
            'password': password,
          })
        : await dioService.post('/api/auth/phone/login', {
            'phone': id,
            'password': password,
          });

    return _sessionFrom(response, 'Invalid login response');
  }

  /// "Continue with Google": the server checks Google's ID token and signs
  /// up (first time) or logs in. [isNew] is true for a brand-new account.
  Future<(String token, AuthUser user, bool isNew)> loginWithGoogle(
      String idToken) async {
    final response =
        await dioService.post('/api/auth/google', {'id_token': idToken});

    final (token, user) = _sessionFrom(response, 'Google sign-in failed. Please try again.');

    return (token, user, response['data']['is_new'] == true);
  }

  /// Phone sign-up: the account is created unconfirmed and a code is sent
  /// to WhatsApp. Finish with [verifyOtp].
  Future<OtpChallenge> registerWithPhone(String phone, String password) async {
    final response = await dioService.post('/api/auth/phone/register', {
      'phone': phone.trim(),
      'password': password,
    });

    return _challengeFrom(response);
  }

  /// Confirms a sign-up with its code. [identifier] is the phone number
  /// (code sent on WhatsApp) or the email address (code sent by email).
  Future<(String token, AuthUser user)> verifyOtp(
      String identifier, String code) async {
    final response = isEmailIdentifier(identifier)
        ? await dioService.post('/api/auth/email/verify', {
            'email': identifier,
            'code': code,
          })
        : await dioService.post('/api/auth/phone/verify', {
            'phone': identifier,
            'code': code,
          });

    return _sessionFrom(response, 'Invalid verification response');
  }

  Future<OtpChallenge> resendOtp(String identifier) async {
    final response = isEmailIdentifier(identifier)
        ? await dioService.post('/api/auth/email/resend', {'email': identifier})
        : await dioService.post('/api/auth/phone/resend', {'phone': identifier});

    return _challengeFrom(response);
  }

  /// Changes the name of the signed-in user and returns the updated user.
  Future<AuthUser> updateName(String name) async {
    final response = await dioService.put(
      '/api/auth/profile',
      {'name': name.trim()},
      requiresAuth: true,
    );

    return _userFrom(response);
  }

  /// Changes the name and the profile photo. A photo travels as multipart, and
  /// PHP only reads multipart on POST, so this is a POST with `_method=PUT`:
  /// the API routes it to the same `PUT /auth/profile` as [updateName].
  Future<AuthUser> updateNameAndPhoto(String name, PickedPhoto photo) async {
    final response = await dioService.post(
      '/api/auth/profile',
      FormData.fromMap({
        '_method': 'PUT',
        'name': name.trim(),
        'image': MultipartFile.fromBytes(photo.bytes, filename: photo.filename),
      }),
      requiresAuth: true,
    );

    return _userFrom(response);
  }

  /// Sets the profile photo (`POST /api/profile/avatar`, multipart field
  /// `avatar`) and returns the updated user.
  Future<AuthUser> uploadAvatar(PickedPhoto photo) async {
    final response = await dioService.post(
      '/api/profile/avatar',
      FormData.fromMap({
        'avatar': MultipartFile.fromBytes(photo.bytes, filename: photo.filename),
      }),
      requiresAuth: true,
    );

    return _userFrom(response);
  }

  /// Removes the profile photo (`DELETE /api/profile/avatar`) and returns the
  /// updated user.
  Future<AuthUser> deleteAvatar() async {
    final response =
        await dioService.delete('/api/profile/avatar', requiresAuth: true);

    return _userFrom(response);
  }

  AuthUser _userFrom(dynamic response) {
    if (response == null || response['data'] == null) {
      throw Exception('Invalid profile response');
    }

    return AuthUser.fromJson(Map<String, dynamic>.from(response['data']));
  }

  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
    required String confirmation,
  }) async {
    await dioService.post(
      '/api/auth/change-password',
      {
        'old_password': oldPassword,
        'new_password': newPassword,
        'new_password_confirmation': confirmation,
      },
      requiresAuth: true,
    );
  }

  /// Deletes the signed-in account for good (the password confirms it).
  Future<void> deleteAccount(String password) async {
    await dioService.post(
      '/api/auth/delete-account',
      {'password': password},
      requiresAuth: true,
    );
  }

  Future<void> logout() async {
    await dioService.post('/api/auth/logout', {}, requiresAuth: true);
  }

  (String, AuthUser) _sessionFrom(dynamic response, String errorMessage) {
    if (response == null || response['data'] == null) {
      throw Exception(errorMessage);
    }

    final data = response['data'];

    return (data['token'] as String, AuthUser.fromJson(data['user']));
  }

  OtpChallenge _challengeFrom(dynamic response) {
    if (response == null || response['data'] == null) {
      throw Exception('Invalid response');
    }

    return OtpChallenge.fromJson(Map<String, dynamic>.from(response['data']));
  }
}
