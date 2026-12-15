import 'package:equatable/equatable.dart';

class SignUpEvent extends Equatable {
  const SignUpEvent();

  @override
  List<Object> get props => [];
}

class SignUpSubmittedEvent extends SignUpEvent {
  /// A phone number (confirmed with a WhatsApp code) or an email address.
  final String identifier;
  final String password;

  /// The password typed a second time; it must match [password].
  final String confirmPassword;

  const SignUpSubmittedEvent({
    required this.identifier,
    required this.password,
    required this.confirmPassword,
  });

  @override
  List<Object> get props => [identifier, password, confirmPassword];
}
