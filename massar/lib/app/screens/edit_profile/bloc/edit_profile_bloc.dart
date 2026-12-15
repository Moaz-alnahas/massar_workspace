import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/auth/auth_repository.dart';
import 'package:massar/app/core/media/photo_picker.dart';
import 'package:massar/app/core/network/dio_service.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/core/auth/user_session.dart';
import 'package:massar/app/screens/edit_profile/bloc/edit_profile_event.dart';
import 'package:massar/app/screens/edit_profile/bloc/edit_profile_state.dart';

/// Changes the signed-in user's name, and optionally their photo
/// (`PUT /api/auth/profile`), and keeps the saved copy of the user in step, so
/// the Profile tab shows it at once.
class EditProfileBloc extends Bloc<EditProfileEvent, EditProfileState> {
  final AuthRepository _authRepository;
  final PhotoPicker? _photoPicker;

  /// The API stores names up to 255 characters.
  static const maxNameLength = 255;

  /// Whether the photo chooser should offer the camera.
  bool get supportsCamera => _photoPicker?.supportsCamera ?? false;

  EditProfileBloc({
    required AuthRepository authRepository,
    PhotoPicker? photoPicker,
  })  : _authRepository = authRepository,
        _photoPicker = photoPicker,
        super(const EditProfileState()) {
    on<NameSubmittedEvent>(_onNameSubmitted);
    on<PhotoPickRequestedEvent>(_onPhotoPickRequested);
    on<PhotoRemovedEvent>(
      (event, emit) => emit(state.copyWith(clearPhoto: true)),
    );
  }

  Future<void> _onPhotoPickRequested(
    PhotoPickRequestedEvent event,
    Emitter<EditProfileState> emit,
  ) async {
    final picker = _photoPicker;
    if (picker == null) return;

    try {
      final photo = await picker.pick(event.source);
      // Backing out of the chooser keeps whatever was there.
      if (photo != null) emit(state.copyWith(photo: photo, clearError: true));
    } catch (_) {
      emit(state.copyWith(
        status: NetworkStatus.failure,
        errorMessage: 'Could not open the photo',
      ));
    }
  }

  Future<void> _onNameSubmitted(
    NameSubmittedEvent event,
    Emitter<EditProfileState> emit,
  ) async {
    final name = event.name.trim();

    if (name.isEmpty) {
      emit(state.copyWith(
        status: NetworkStatus.failure,
        errorMessage: 'Please enter your name',
      ));
      return;
    }
    if (name.length > maxNameLength) {
      emit(state.copyWith(
        status: NetworkStatus.failure,
        errorMessage: 'The name is too long',
      ));
      return;
    }

    emit(state.copyWith(status: NetworkStatus.inProgress, clearError: true));

    try {
      final photo = state.photo;
      final user = photo == null
          ? await _authRepository.updateName(name)
          : await _authRepository.updateNameAndPhoto(name, photo);
      await UserSession.save(user);

      emit(state.copyWith(status: NetworkStatus.success, clearError: true));
    } on ApiException catch (e) {
      emit(state.copyWith(
        status: NetworkStatus.failure,
        errorMessage: e.displayMessage,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: NetworkStatus.failure,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }
}
