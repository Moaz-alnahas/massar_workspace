import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/utils/app_logger.dart';

/// Developer log of every bloc's lifecycle and state changes. `main.dart`
/// installs it in debug builds only.
class MyBlocObserver extends BlocObserver {
  @override
  void onCreate(BlocBase bloc) {
    super.onCreate(bloc);
    appLog('onCreate -- ${bloc.runtimeType}');
  }

  @override
  void onChange(BlocBase bloc, Change change) {
    super.onChange(bloc, change);
    appLog('onChange -- ${bloc.runtimeType}, $change');
  }

  @override
  void onError(BlocBase bloc, Object error, StackTrace stackTrace) {
    appLog('onError -- ${bloc.runtimeType}, $error');
    super.onError(bloc, error, stackTrace);
  }

  @override
  void onClose(BlocBase bloc) {
    super.onClose(bloc);
    appLog('onClose -- ${bloc.runtimeType}');
  }
}
