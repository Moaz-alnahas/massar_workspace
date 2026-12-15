import 'dart:async';
import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/auth/auth_user.dart';
import 'package:massar/app/core/auth/user_session.dart';
import 'package:massar/app/core/secure_storage/secure_storage.dart';
import 'package:massar/app/screens/profile/bloc/profile_event.dart';
import 'package:massar/app/screens/profile/bloc/profile_state.dart';

/// The signed-in user for a header (Home's avatar, the Profile tab, Edit
/// profile). Follows [UserSession.changes], so a new name or photo saved on
/// any screen shows everywhere at once.
class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  late final StreamSubscription<AuthUser> _changes;

  ProfileBloc() : super(const ProfileState()) {
    on<ProfileLoadedEvent>(_onLoaded);
    on<ProfileUserChangedEvent>(
      (event, emit) => emit(ProfileState(user: event.user)),
    );
    _changes =
        UserSession.changes.listen((user) => add(ProfileUserChangedEvent(user)));
  }

  Future<void> _onLoaded(
    ProfileLoadedEvent event,
    Emitter<ProfileState> emit,
  ) async {
    try {
      final saved = await secureStorage.getUser();
      if (saved == null || saved.isEmpty) return;

      emit(ProfileState(
        user: AuthUser.fromJson(Map<String, dynamic>.from(jsonDecode(saved))),
      ));
    } catch (_) {
      // An unreadable saved user just leaves the header without a name.
    }
  }

  @override
  Future<void> close() async {
    await _changes.cancel();
    return super.close();
  }
}
