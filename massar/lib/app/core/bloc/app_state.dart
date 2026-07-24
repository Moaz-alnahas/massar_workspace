import 'package:equatable/equatable.dart';

class AppState extends Equatable {
  const AppState();

  @override
  List<Object> get props => [];
}

class AppInitial extends AppState {}

class AppStarted extends AppState {}

class IsLoggedIn extends AppState {}

class IsNotLoggedIn extends AppState {}
