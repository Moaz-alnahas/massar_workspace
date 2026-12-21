import 'package:equatable/equatable.dart';
import 'package:massar/app/core/network/network_status.dart';

class LoginState extends Equatable {
  final NetworkStatus status;
  final String? errorMessage;

  /// The password was right but the phone number (or email) was never
  /// confirmed: the screen sends the user to the code screen for [phone].
  final bool needsVerification;
  final String? phone;

  const LoginState({
    this.status = NetworkStatus.initial,
    this.errorMessage,
    this.needsVerification = false,
    this.phone,
  });

  LoginState copyWith({
    NetworkStatus? status,
    String? errorMessage,
    bool? needsVerification,
    String? phone,
    bool clearError = false,
    bool clearVerification = false,
  }) {
    return LoginState(
      status: status ?? this.status,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      needsVerification: clearVerification
          ? false
          : (needsVerification ?? this.needsVerification),
      phone: clearVerification ? null : (phone ?? this.phone),
    );
  }

  @override
  List<Object?> get props => [status, errorMessage, needsVerification, phone];
}
