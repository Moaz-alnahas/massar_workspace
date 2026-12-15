import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/auth/auth_repository.dart';
import 'package:massar/app/core/auth/user_session.dart';
import 'package:massar/app/core/media/photo_picker.dart';
import 'package:massar/app/core/network/dio_service.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/screens/profile_photo/bloc/profile_photo_event.dart';
import 'package:massar/app/screens/profile_photo/bloc/profile_photo_state.dart';

/// Changes or deletes the signed-in user's photo on the server
/// (`POST` / `DELETE /api/profile/avatar`). The updated user is saved with
/// [UserSession.save], which refreshes every avatar in the app.
class ProfilePhotoBloc extends Bloc<ProfilePhotoEvent, ProfilePhotoState> {
  final AuthRepository _authRepository;
  final PhotoPicker _photoPicker;

  bool get supportsCamera => _photoPicker.supportsCamera;

  ProfilePhotoBloc({
    required AuthRepository authRepository,
    required PhotoPicker photoPicker,
  })  : _authRepository = authRepository,
        _photoPicker = photoPicker,
        super(const ProfilePhotoState()) {
    on<ProfilePhotoPickRequested>(_onPick);
    on<ProfilePhotoDeleteRequested>(_onDelete);
  }

  Future<void> _onPick(
    ProfilePhotoPickRequested event,
    Emitter<ProfilePhotoState> emit,
  ) async {
    if (state.isBusy) return;

    final PickedPhoto? photo;
    try {
      photo = await _photoPicker.pick(event.source);
    } catch (_) {
      // e.g. camera permission refused
      emit(const ProfilePhotoState(
        status: NetworkStatus.failure,
        action: ProfilePhotoAction.upload,
        errorMessage: 'Could not open the photo',
      ));
      return;
    }
    // Backed out of the chooser: nothing changes.
    if (photo == null) return;

    emit(ProfilePhotoState(
      status: NetworkStatus.inProgress,
      action: ProfilePhotoAction.upload,
      preview: photo,
    ));

    try {
      final user = await _authRepository.uploadAvatar(photo);
      await UserSession.save(user);
      emit(const ProfilePhotoState(
        status: NetworkStatus.success,
        action: ProfilePhotoAction.upload,
      ));
    } catch (e) {
      emit(ProfilePhotoState(
        status: NetworkStatus.failure,
        action: ProfilePhotoAction.upload,
        errorMessage: _message(e),
      ));
    }
  }

  Future<void> _onDelete(
    ProfilePhotoDeleteRequested event,
    Emitter<ProfilePhotoState> emit,
  ) async {
    if (state.isBusy) return;

    emit(const ProfilePhotoState(
      status: NetworkStatus.inProgress,
      action: ProfilePhotoAction.delete,
    ));

    try {
      final user = await _authRepository.deleteAvatar();
      await UserSession.save(user);
      emit(const ProfilePhotoState(
        status: NetworkStatus.success,
        action: ProfilePhotoAction.delete,
      ));
    } catch (e) {
      emit(ProfilePhotoState(
        status: NetworkStatus.failure,
        action: ProfilePhotoAction.delete,
        errorMessage: _message(e),
      ));
    }
  }

  static String _message(Object e) => e is ApiException
      ? e.displayMessage
      : e.toString().replaceFirst('Exception: ', '');
}
