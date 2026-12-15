import 'package:equatable/equatable.dart';

class OtpEvent extends Equatable {
  const OtpEvent();

  @override
  List<Object> get props => [];
}

/// The screen opened. [sendCode] is true when no code is on its way yet
/// (e.g. the user tried to log in with a number they never confirmed);
/// otherwise a code was just sent and is valid for [expiresIn] seconds.
class OtpStartedEvent extends OtpEvent {
  final int expiresIn;
  final bool sendCode;

  const OtpStartedEvent({this.expiresIn = 60, this.sendCode = false});

  @override
  List<Object> get props => [expiresIn, sendCode];
}

class OtpSubmittedEvent extends OtpEvent {
  final String code;

  const OtpSubmittedEvent(this.code);

  @override
  List<Object> get props => [code];
}

/// The user changed the digits: a message about the previous try is stale.
class OtpCodeEditedEvent extends OtpEvent {
  const OtpCodeEditedEvent();
}

class OtpResendRequestedEvent extends OtpEvent {}
