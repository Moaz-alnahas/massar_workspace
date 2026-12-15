import 'package:equatable/equatable.dart';
import 'package:massar/app/core/auth/auth_user.dart';

abstract class ProfileEvent extends Equatable {
  const ProfileEvent();

  @override
  List<Object?> get props => [];
}

/// (Re)reads the saved user - on opening the tab and after the name changed.
class ProfileLoadedEvent extends ProfileEvent {
  const ProfileLoadedEvent();
}

/// The user was saved somewhere else in the app (new name or photo).
class ProfileUserChangedEvent extends ProfileEvent {
  final AuthUser user;
  const ProfileUserChangedEvent(this.user);

  @override
  List<Object?> get props => [user.id, user.name, user.profileImage];
}
