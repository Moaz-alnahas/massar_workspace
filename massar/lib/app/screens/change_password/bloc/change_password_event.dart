import 'package:equatable/equatable.dart';

abstract class ChangePasswordEvent extends Equatable {
  const ChangePasswordEvent();

  @override
  List<Object> get props => [];
}

class PasswordSubmittedEvent extends ChangePasswordEvent {
  final String currentPassword;
  final String newPassword;
  final String confirmation;

  const PasswordSubmittedEvent({
    required this.currentPassword,
    required this.newPassword,
    required this.confirmation,
  });

  @override
  List<Object> get props => [currentPassword, newPassword, confirmation];
}
