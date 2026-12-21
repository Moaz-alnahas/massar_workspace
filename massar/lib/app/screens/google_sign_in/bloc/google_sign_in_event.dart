import 'package:equatable/equatable.dart';

class GoogleSignInEvent extends Equatable {
  const GoogleSignInEvent();

  @override
  List<Object> get props => [];
}

/// "Continue with Google" was tapped.
class GoogleSignInRequestedEvent extends GoogleSignInEvent {
  const GoogleSignInRequestedEvent();
}
