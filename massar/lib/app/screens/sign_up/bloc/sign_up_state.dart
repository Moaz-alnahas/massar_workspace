import 'package:equatable/equatable.dart';
import 'package:massar/app/core/network/network_status.dart';

class SignUpState extends Equatable {
  final NetworkStatus status;
  final String? errorMessage;

  /// Set when a phone sign-up succeeded: the number a code was sent to.
  /// Null on success means an email account was created and logged in.
  final String? verificationPhone;
  final int expiresIn;

  const SignUpState({
    this.status = NetworkStatus.initial,
    this.errorMessage,
    this.verificationPhone,
    this.expiresIn = 60,
  });

  SignUpState copyWith({
    NetworkStatus? status,
    String? errorMessage,
    String? verificationPhone,
    int? expiresIn,
    bool clearError = false,
    bool clearVerification = false,
  }) {
    return SignUpState(
      status: status ?? this.status,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      verificationPhone: clearVerification
          ? null
          : (verificationPhone ?? this.verificationPhone),
      expiresIn: expiresIn ?? this.expiresIn,
    );
  }

  @override
  List<Object?> get props =>
      [status, errorMessage, verificationPhone, expiresIn];
}
