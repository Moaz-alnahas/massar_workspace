import 'package:flutter/material.dart';
import 'package:massar/app/core/network/local_host.dart';
import 'package:massar/app/core/resource/app_colors.dart';

/// The signed-in user's round picture: their own photo when they have one,
/// otherwise (and while it loads, or if it cannot be loaded) the first letter
/// of their name, or a person icon. Never a stock photo of a stranger.
class UserAvatar extends StatelessWidget {
  /// The photo as the API gives it (a relative `/storage/...` path or a full
  /// URL); null or empty when the user has none.
  final String? photo;

  /// One letter, or empty for the person icon.
  final String initial;
  final double radius;

  /// Colour of the letter / icon. Defaults to the screen's text colour.
  final Color? color;

  const UserAvatar({
    super.key,
    this.photo,
    this.initial = '',
    this.radius = 20,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final fg = color ?? context.appColors.onScreen;
    final hasPhoto = photo != null && photo!.isNotEmpty;

    return CircleAvatar(
      radius: radius,
      backgroundColor: fg.withValues(alpha: 0.12),
      foregroundImage: hasPhoto ? NetworkImage(imageUrl(photo!)) : null,
      // A broken photo just leaves the letter showing, with no red error in
      // the console.
      onForegroundImageError: hasPhoto ? (_, __) {} : null,
      child: initial.isEmpty
          ? Icon(Icons.person, size: radius, color: fg)
          : Text(
              initial,
              style: TextStyle(
                color: fg,
                fontSize: radius * 0.8,
                fontWeight: FontWeight.w600,
              ),
            ),
    );
  }
}
