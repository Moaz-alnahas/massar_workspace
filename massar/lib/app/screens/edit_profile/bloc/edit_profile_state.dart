import 'package:equatable/equatable.dart';
import 'package:massar/app/core/media/photo_picker.dart';
import 'package:massar/app/core/network/network_status.dart';

class EditProfileState extends Equatable {
  final NetworkStatus status;
  final String? errorMessage;

  /// A photo the user picked and has not saved yet.
  final PickedPhoto? photo;

  const EditProfileState({
    this.status = NetworkStatus.initial,
    this.errorMessage,
    this.photo,
  });

  EditProfileState copyWith({
    NetworkStatus? status,
    String? errorMessage,
    PickedPhoto? photo,
    bool clearError = false,
    bool clearPhoto = false,
  }) =>
      EditProfileState(
        status: status ?? this.status,
        errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
        photo: clearPhoto ? null : (photo ?? this.photo),
      );

  @override
  List<Object?> get props => [status, errorMessage, photo];
}
