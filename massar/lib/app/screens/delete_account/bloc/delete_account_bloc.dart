import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/auth/auth_repository.dart';
import 'package:massar/app/core/network/dio_service.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/core/secure_storage/secure_storage.dart';
import 'package:massar/app/screens/delete_account/bloc/delete_account_event.dart';
import 'package:massar/app/screens/delete_account/bloc/delete_account_state.dart';

/// "Delete account" (`POST /api/auth/delete-account`). When the server has
/// deleted it, the saved session is cleared too: its token no longer works.
class DeleteAccountBloc extends Bloc<DeleteAccountEvent, DeleteAccountState> {
  final AuthRepository _authRepository;

  DeleteAccountBloc({required AuthRepository authRepository})
      : _authRepository = authRepository,
        super(const DeleteAccountState()) {
    on<DeleteAccountSubmittedEvent>(_onSubmitted);
  }

  Future<void> _onSubmitted(
    DeleteAccountSubmittedEvent event,
    Emitter<DeleteAccountState> emit,
  ) async {
    // A second tap while the first is still running changes nothing.
    if (state.status == NetworkStatus.inProgress) return;

    if (event.password.isEmpty) {
      emit(state.copyWith(
        status: NetworkStatus.failure,
        errorMessage: 'Please enter your password',
      ));
      return;
    }

    emit(state.copyWith(status: NetworkStatus.inProgress, clearError: true));

    try {
      await _authRepository.deleteAccount(event.password);
      await secureStorage.deleteCatalogData();
      await secureStorage.logout();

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
}
