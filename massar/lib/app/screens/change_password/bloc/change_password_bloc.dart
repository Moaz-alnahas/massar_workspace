import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/auth/auth_repository.dart';
import 'package:massar/app/core/network/dio_service.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/screens/change_password/bloc/change_password_event.dart';
import 'package:massar/app/screens/change_password/bloc/change_password_state.dart';

/// `POST /api/auth/change-password`. The cheap checks (empty, too short, not
/// matching) are done here first so the user gets an answer without a request;
/// the server stays the judge of the current password.
class ChangePasswordBloc extends Bloc<ChangePasswordEvent, ChangePasswordState> {
  final AuthRepository _authRepository;

  ChangePasswordBloc({required AuthRepository authRepository})
      : _authRepository = authRepository,
        super(const ChangePasswordState()) {
    on<PasswordSubmittedEvent>(_onSubmitted);
  }

  Future<void> _onSubmitted(
    PasswordSubmittedEvent event,
    Emitter<ChangePasswordState> emit,
  ) async {
    final error = _validate(event);
    if (error != null) {
      emit(state.copyWith(status: NetworkStatus.failure, errorMessage: error));
      return;
    }

    emit(state.copyWith(status: NetworkStatus.inProgress, clearError: true));

    try {
      await _authRepository.changePassword(
        oldPassword: event.currentPassword,
        newPassword: event.newPassword,
        confirmation: event.confirmation,
      );

      emit(state.copyWith(status: NetworkStatus.success, clearError: true));
    } on ApiException catch (e) {
      emit(state.copyWith(
        status: NetworkStatus.failure,
        errorMessage: e.displayMessage,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: NetworkStatus.failure,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }

  String? _validate(PasswordSubmittedEvent event) {
    if (event.currentPassword.isEmpty ||
        event.newPassword.isEmpty ||
        event.confirmation.isEmpty) {
      return 'Please fill in all the fields';
    }
    if (event.newPassword.length < 6) {
      return 'Password must be at least 6 characters';
    }
    if (event.newPassword != event.confirmation) {
      return 'The new passwords do not match';
    }
    return null;
  }
}
