import 'package:equatable/equatable.dart';
import 'package:massar/app/core/media/photo_picker.dart';

abstract class ProfilePhotoEvent extends Equatable {
  const ProfilePhotoEvent();

  @override
  List<Object?> get props => [];
}

/// Opens the gallery or the camera, then uploads what the user picked.
class ProfilePhotoPickRequested extends ProfilePhotoEvent {
  final PhotoSource source;
  const ProfilePhotoPickRequested(this.source);

  @override
  List<Object?> get props => [source];
}

/// Removes the photo on the server.
class ProfilePhotoDeleteRequested extends ProfilePhotoEvent {
  const ProfilePhotoDeleteRequested();
}
