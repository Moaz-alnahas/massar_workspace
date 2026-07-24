// auth_service.dart
import 'package:massar/app/core/auth/auth_user.dart';
import 'package:massar/app/core/network/dio_service.dart';

class AuthService {
  final DioService dioService;

  AuthService(this.dioService);

  Future<(String token, AuthUser user)> login(
      String email, String password) async {
    final response = await dioService.post('/api/auth/login', {
      'email': email,
      'password': password,
    });

    if (response == null || response['data'] == null) {
      throw Exception('Invalid login response');
    }

    final data = response['data'];
    final token = data['token'] as String;
    final user = AuthUser.fromJson(data['user']);

    return (token, user);
  }

  Future<void> logout() async {
    await dioService.post('/api/auth/logout', {}, requiresAuth: true);
  }
}
