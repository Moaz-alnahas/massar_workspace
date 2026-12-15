// auth_repository.dart
import 'package:massar/app/core/auth/auth_service.dart';
import 'package:massar/app/core/auth/auth_user.dart';
import 'package:massar/app/core/auth/otp_challenge.dart';
import 'package:massar/app/core/media/photo_picker.dart';

class AuthRepository {
  final AuthService service;

  AuthRepository({required this.service});

  Future<(String token, AuthUser user)> login(
      String identifier, String password) async {
    return await service.login(identifier, password);
  }

  Future<(String token, AuthUser user)> registerWithEmail(
      String email, String password) async {
    return await service.registerWithEmail(email, password);
  }

  Future<OtpChallenge> registerWithPhone(String phone, String password) async {
    return await service.registerWithPhone(phone, password);
  }

  Future<(String token, AuthUser user)> verifyOtp(
      String phone, String code) async {
    return await service.verifyOtp(phone, code);
  }

  Future<OtpChallenge> resendOtp(String phone) async {
    return await service.resendOtp(phone);
  }

  Future<AuthUser> updateName(String name) async {
    return await service.updateName(name);
  }

  Future<AuthUser> updateNameAndPhoto(String name, PickedPhoto photo) async {
    return await service.updateNameAndPhoto(name, photo);
  }

  Future<AuthUser> uploadAvatar(PickedPhoto photo) async {
    return await service.uploadAvatar(photo);
  }

  Future<AuthUser> deleteAvatar() async {
    return await service.deleteAvatar();
  }

  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
    required String confirmation,
  }) async {
    await service.changePassword(
      oldPassword: oldPassword,
      newPassword: newPassword,
      confirmation: confirmation,
    );
  }

  Future<void> deleteAccount(String password) async {
    await service.deleteAccount(password);
  }

  Future<void> logout() async {
    await service.logout();
  }
}
