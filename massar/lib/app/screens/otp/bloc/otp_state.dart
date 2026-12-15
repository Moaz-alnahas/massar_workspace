import 'package:equatable/equatable.dart';
import 'package:massar/app/core/network/network_status.dart';

class OtpState extends Equatable {
  /// `inProgress` while the typed code is being checked, `failure` when it
  /// was refused, `success` once the number is confirmed (and logged in).
  final NetworkStatus status;
  final String? errorMessage;

  /// When the current code stops working (null until a code is known).
  final DateTime? expiresAt;

  /// When "Resend code" unlocks: shortly after a code is sent, even while it
  /// is still valid (a code that never arrived should not mean waiting for it
  /// to expire).
  final DateTime? resendAvailableAt;

  /// A new code is being requested.
  final bool isResending;

  /// The number is confirmed but the account still has a stand-in name, so
  /// the "complete your profile" step comes next.
  final bool needsProfileSetup;

  const OtpState({
    this.status = NetworkStatus.initial,
    this.errorMessage,
    this.expiresAt,
    this.resendAvailableAt,
    this.isResending = false,
    this.needsProfileSetup = false,
  });

  OtpState copyWith({
    NetworkStatus? status,
    String? errorMessage,
    DateTime? expiresAt,
    DateTime? resendAvailableAt,
    bool? isResending,
    bool? needsProfileSetup,
    bool clearError = false,
  }) {
    return OtpState(
      status: status ?? this.status,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      expiresAt: expiresAt ?? this.expiresAt,
      resendAvailableAt: resendAvailableAt ?? this.resendAvailableAt,
      isResending: isResending ?? this.isResending,
      needsProfileSetup: needsProfileSetup ?? this.needsProfileSetup,
    );
  }

  @override
  List<Object?> get props => [
        status,
        errorMessage,
        expiresAt,
        resendAvailableAt,
        isResending,
        needsProfileSetup,
      ];
}
