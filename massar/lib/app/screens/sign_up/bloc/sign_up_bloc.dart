import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/auth/auth_repository.dart';
import 'package:massar/app/core/auth/auth_service.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/core/secure_storage/secure_storage.dart';
import 'package:massar/app/screens/sign_up/bloc/sign_up_event.dart';
import 'package:massar/app/screens/sign_up/bloc/sign_up_state.dart';

class SignUpBloc extends Bloc<SignUpEvent, SignUpState> {
  final AuthRepository _authRepository;

  SignUpBloc({required AuthRepository authRepository})
      : _authRepository = authRepository,
        super(const SignUpState()) {
    on<SignUpSubmittedEvent>(signUpSubmittedEvent);
  }

  Future<void> signUpSubmittedEvent(
      SignUpSubmittedEvent event, Emitter<SignUpState> emit) async {
    final identifier = event.identifier.trim();

    if (identifier.isEmpty || event.password.isEmpty) {
      emit(state.copyWith(
        status: NetworkStatus.failure,
        errorMessage: "Please enter your phone number or email, and password",
        clearVerification: true,
      ));
      return;
    }

    if (event.password.length < 6) {
      emit(state.copyWith(
        status: NetworkStatus.failure,
        errorMessage: "Password must be at least 6 characters",
        clearVerification: true,
      ));
      return;
    }

    // Compared exactly as typed: a space at the end is part of a password.
    if (event.password != event.confirmPassword) {
      emit(state.copyWith(
        status: NetworkStatus.failure,
        errorMessage: "The passwords do not match",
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
      if (isEmailIdentifier(identifier)) {
        // Outside Syria: no WhatsApp step, the account is ready right away.
        final (token, user) =
            await _authRepository.registerWithEmail(identifier, event.password);

        await secureStorage.saveSession(token, user);

        emit(state.copyWith(status: NetworkStatus.success, clearError: true));
      } else {
        final challenge =
            await _authRepository.registerWithPhone(identifier, event.password);

        emit(state.copyWith(
          status: NetworkStatus.success,
          verificationPhone: challenge.phone,
          expiresIn: challenge.expiresIn,
          clearError: true,
        ));
      }
    } catch (e) {
      emit(state.copyWith(
        status: NetworkStatus.failure,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }
}
