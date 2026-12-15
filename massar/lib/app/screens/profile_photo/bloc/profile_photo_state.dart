import 'package:equatable/equatable.dart';
import 'package:massar/app/core/media/photo_picker.dart';
import 'package:massar/app/core/network/network_status.dart';

enum ProfilePhotoAction { none, upload, delete }

class ProfilePhotoState extends Equatable {
  final NetworkStatus status;

  /// What the last (or running) request does.
  final ProfilePhotoAction action;

  /// The picked photo while it uploads, shown in the avatar right away.
  final PickedPhoto? preview;
  final String? errorMessage;

  const ProfilePhotoState({
    this.status = NetworkStatus.initial,
    this.action = ProfilePhotoAction.none,
    this.preview,
    this.errorMessage,
  });

  bool get isBusy => status == NetworkStatus.inProgress;

  @override
  List<Object?> get props => [status, action, preview, errorMessage];
}
