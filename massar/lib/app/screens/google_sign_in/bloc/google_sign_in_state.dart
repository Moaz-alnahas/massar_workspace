import 'package:equatable/equatable.dart';
import 'package:massar/app/core/network/network_status.dart';

class GoogleSignInState extends Equatable {
  /// `success` once signed in to Massar with the Google account.
  final NetworkStatus status;
  final String? errorMessage;

  /// The account was created just now: the profile step comes next.
  final bool isNewAccount;

  const GoogleSignInState({
    this.status = NetworkStatus.initial,
    this.errorMessage,
    this.isNewAccount = false,
  });

  @override
  List<Object?> get props => [status, errorMessage, isNewAccount];
}
