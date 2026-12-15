import 'package:equatable/equatable.dart';
import 'package:massar/app/core/network/network_status.dart';

class DeleteAccountState extends Equatable {
  final NetworkStatus status;
  final String? errorMessage;

  const DeleteAccountState({
    this.status = NetworkStatus.initial,
    this.errorMessage,
  });

  DeleteAccountState copyWith({
    NetworkStatus? status,
    String? errorMessage,
    bool clearError = false,
  }) =>
      DeleteAccountState(
        status: status ?? this.status,
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      );

  @override
  List<Object?> get props => [status, errorMessage];
}
