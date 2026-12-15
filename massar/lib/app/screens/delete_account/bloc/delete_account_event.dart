import 'package:equatable/equatable.dart';

abstract class DeleteAccountEvent extends Equatable {
  const DeleteAccountEvent();

  @override
  List<Object> get props => [];
}

/// The user confirmed: delete the account, proving it with [password].
class DeleteAccountSubmittedEvent extends DeleteAccountEvent {
  final String password;
  const DeleteAccountSubmittedEvent(this.password);

  @override
  List<Object> get props => [password];
}
