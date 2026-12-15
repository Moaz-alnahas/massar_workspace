// ignore: depend_on_referenced_packages
import 'package:bloc/bloc.dart';
import 'package:massar/app/core/auth/auth_repository.dart';
import 'package:massar/app/core/bloc/app_event.dart';
import 'package:massar/app/core/bloc/app_state.dart';
import 'package:massar/app/core/secure_storage/secure_storage.dart';

class AppBloc extends Bloc<AppEvent, AppState> {
  final AuthRepository authRepository;

  AppBloc(this.authRepository) : super(AppInitial()) {
    on<OnstatedApp>(onStartApp);
    on<LoginRequested>(_onLogin);
    on<LogoutRequested>(_onLogout);
  }

  Future<void> onStartApp(
    OnstatedApp event,
    Emitter<AppState> emit,
  ) async {
    final token = await secureStorage.getToken();

    if (token != null && token.isNotEmpty) {
      emit(IsLoggedIn());
    } else {
      emit(IsNotLoggedIn());
    }
  }

  void _onLogin(LoginRequested event, Emitter<AppState> emit) async {
    final token = await secureStorage.getToken();

    if (token != null && token.isNotEmpty) {
      emit(IsLoggedIn());
    } else {
      emit(IsNotLoggedIn());
    }
  }

  void _onLogout(LogoutRequested event, Emitter<AppState> emit) async {
    try {
      await authRepository.logout();
    } catch (_) {
      // Best-effort server-side token revoke; still clear the local
      // session below even if the request fails (e.g. token already
      // expired or no connectivity) so the user is never stuck logged in.
    }
    await secureStorage.logout();
    emit(IsNotLoggedIn());
  }
}
