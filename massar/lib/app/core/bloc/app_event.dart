import 'package:equatable/equatable.dart';

class AppEvent extends Equatable {
  const AppEvent();

  @override
  List<Object> get props => [];
}

class OnstatedApp extends AppEvent {}

class LoginRequested extends AppEvent {}

class LogoutRequested extends AppEvent {}
