import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/auth/auth_repository.dart';
import 'package:massar/app/core/network/dio_service.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/core/secure_storage/secure_storage.dart';
import 'package:massar/app/screens/login/bloc/login_event.dart';
import 'package:massar/app/screens/login/bloc/login_state.dart';

class LoginBloc extends Bloc<LoginEvent, LoginState> {
  final AuthRepository _authRepository;

  LoginBloc({required AuthRepository authRepository})
      : _authRepository = authRepository,
        super(const LoginState()) {
    on<LoginSubmittedEvent>(loginSubmittedEvent);
  }

  Future<void> loginSubmittedEvent(
      LoginSubmittedEvent event, Emitter<LoginState> emit) async {
    final identifier = event.identifier.trim();

    if (identifier.isEmpty || event.password.isEmpty) {
      emit(state.copyWith(
        status: NetworkStatus.failure,
        errorMessage: "Please enter your phone number or email, and password",
        clearVerification: true,
      ));
      return;
    }

    emit(state.copyWith(
      status: NetworkStatus.inProgress,
      clearError: true,
      clearVerification: true,
    ));

    try {
      final (token, user) =
          await _authRepository.login(identifier, event.password);

      await secureStorage.saveSession(token, user);

      emit(state.copyWith(status: NetworkStatus.success, clearError: true));
    } on ApiException catch (e) {
      final payload = e.payload;

      // Right password, but the phone number or email was never confirmed.
      if (e.statusCode == 403 && payload?['requires_verification'] == true) {
        emit(state.copyWith(
          status: NetworkStatus.failure,
          errorMessage: e.message,
          needsVerification: true,
          phone: (payload?['phone'] ?? payload?['email']) as String?,
        ));
        return;
      }

      emit(state.copyWith(
        status: NetworkStatus.failure,
        errorMessage: e.message,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: NetworkStatus.failure,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }
}
