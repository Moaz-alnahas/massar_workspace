import 'package:equatable/equatable.dart';
import 'package:massar/app/core/network/network_status.dart';

class ChangePasswordState extends Equatable {
  final NetworkStatus status;
  final String? errorMessage;

  const ChangePasswordState({
    this.status = NetworkStatus.initial,
    this.errorMessage,
  });

  ChangePasswordState copyWith({
    NetworkStatus? status,
    String? errorMessage,
    bool clearError = false,
  }) =>
      ChangePasswordState(
        status: status ?? this.status,
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      );

  @override
  List<Object?> get props => [status, errorMessage];
}
