// auth_repository.dart
import 'package:massar/app/core/auth/auth_service.dart';
import 'package:massar/app/core/auth/auth_user.dart';

class AuthRepository {
  final AuthService service;

  AuthRepository({required this.service});

  Future<(String token, AuthUser user)> login(
      String email, String password) async {
    return await service.login(email, password);
  }

  Future<void> logout() async {
    await service.logout();
  }
}
