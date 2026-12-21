import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/auth/auth_repository.dart';
import 'package:massar/app/core/auth/google_sign_in_client.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/core/secure_storage/secure_storage.dart';
import 'package:massar/app/screens/google_sign_in/bloc/google_sign_in_event.dart';
import 'package:massar/app/screens/google_sign_in/bloc/google_sign_in_state.dart';

/// Signs in (or up) with a Google account. Google has already confirmed the
/// email, so there is no code step.
class GoogleSignInBloc extends Bloc<GoogleSignInEvent, GoogleSignInState> {
  final AuthRepository _authRepository;
  final GoogleSignInClient _google;

  GoogleSignInBloc({
    required AuthRepository authRepository,
    required GoogleSignInClient google,
  })  : _authRepository = authRepository,
        _google = google,
        super(const GoogleSignInState()) {
    on<GoogleSignInRequestedEvent>(_onRequested);
  }

  Future<void> _onRequested(
      GoogleSignInRequestedEvent event, Emitter<GoogleSignInState> emit) async {
    if (state.status == NetworkStatus.inProgress) return;

    emit(const GoogleSignInState(status: NetworkStatus.inProgress));

    try {
      final idToken = await _google.idToken();

      // Closed the account picker: nothing happened, nothing to say.
      if (idToken == null) {
        emit(const GoogleSignInState());
        return;
      }

      final (token, user, isNew) = await _authRepository.loginWithGoogle(idToken);

      await secureStorage.saveSession(token, user);

      emit(GoogleSignInState(status: NetworkStatus.success, isNewAccount: isNew));
    } catch (e) {
      emit(GoogleSignInState(
        status: NetworkStatus.failure,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }
}
