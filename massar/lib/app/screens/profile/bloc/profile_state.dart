import 'package:equatable/equatable.dart';
import 'package:massar/app/core/auth/auth_user.dart';

class ProfileState extends Equatable {
  /// The signed-in user as saved on this device; null until read (or when the
  /// saved copy is missing or unreadable).
  final AuthUser? user;

  const ProfileState({this.user});

  /// Phone-only accounts get a placeholder name ("user_9639...") when they
  /// sign up; showing it as a *name* would look like a bug, so the header
  /// falls back to the phone number or email instead.
  String get displayName {
    final u = user;
    if (u == null) return '';
    if (u.name.isNotEmpty && !u.hasPlaceholderName) return u.name;
    return u.phone != null ? '+${u.phone}' : (u.email ?? u.name);
  }

  /// The first letter of the name for the avatar; empty when there is none
  /// (a number such as "+963...", or nothing loaded yet).
  String get initial {
    final name = displayName.trim();
    if (name.isEmpty) return '';
    final first = String.fromCharCode(name.runes.first);
    return RegExp(r'\p{L}', unicode: true).hasMatch(first)
        ? first.toUpperCase()
        : '';
  }

  /// What the "edit name" field starts with: the real name, or nothing while
  /// the account still has the placeholder.
  String get editableName {
    final u = user;
    if (u == null || u.hasPlaceholderName) return '';
    return u.name;
  }

  /// The profile photo as the API gives it (a relative `/storage/...` path or
  /// a full URL), null when the user has none.
  String? get imageUrl {
    final image = user?.profileImage;
    return image == null || image.isEmpty ? null : image;
  }

  @override
  List<Object?> get props =>
      [user?.id, user?.name, user?.email, user?.phone, user?.profileImage];
}
