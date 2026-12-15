import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/di.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/media/photo_picker.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/widget/user_avatar.dart';
import 'package:massar/app/screens/profile_photo/bloc/profile_photo_bloc.dart';
import 'package:massar/app/screens/profile_photo/bloc/profile_photo_event.dart';
import 'package:massar/app/screens/profile_photo/bloc/profile_photo_state.dart';

/// The signed-in user's avatar with a camera badge. Tapping it opens a sheet:
/// Choose from gallery, Take a photo, and Delete photo (only when there is
/// one). While the photo uploads or is deleted the avatar shows a spinner;
/// afterwards every avatar in the app shows the new photo.
class EditableAvatar extends StatelessWidget {
  /// The current photo as the API gives it; null or empty when none.
  final String? photo;
  final String initial;
  final double radius;
  final Color? color;

  const EditableAvatar({
    super.key,
    this.photo,
    this.initial = '',
    this.radius = 50,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ProfilePhotoBloc>(
      create: (_) => locator<ProfilePhotoBloc>(),
      child: _EditableAvatarView(
        photo: photo,
        initial: initial,
        radius: radius,
        color: color,
      ),
    );
  }
}

enum _PhotoChoice { gallery, camera, delete }

class _EditableAvatarView extends StatelessWidget {
  final String? photo;
  final String initial;
  final double radius;
  final Color? color;

  const _EditableAvatarView({
    required this.photo,
    required this.initial,
    required this.radius,
    required this.color,
  });

  bool get _hasPhoto => photo != null && photo!.isNotEmpty;

  Future<void> _openSheet(BuildContext context) async {
    final bloc = context.read<ProfilePhotoBloc>();
    if (bloc.state.isBusy) return;

    final colors = context.appColors;
    final s = context.s;

    final choice = await showModalBottomSheet<_PhotoChoice>(
      context: context,
      backgroundColor: colors.sheet,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.h)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: EdgeInsets.only(bottom: AppSpacing.sm),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.xs,
                ),
                child: Text(
                  s.profilePhoto,
                  style: TextStyle(
                    color: colors.onSheet,
                    fontSize: 17.h,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              _SheetOption(
                icon: Icons.photo_library_outlined,
                label: s.chooseFromGallery,
                onTap: () => Navigator.pop(sheetContext, _PhotoChoice.gallery),
              ),
              if (bloc.supportsCamera)
                _SheetOption(
                  icon: Icons.photo_camera_outlined,
                  label: s.takePhoto,
                  onTap: () => Navigator.pop(sheetContext, _PhotoChoice.camera),
                ),
              if (_hasPhoto)
                _SheetOption(
                  icon: Icons.delete_outline_rounded,
                  label: s.deletePhoto,
                  color: colors.error,
                  onTap: () => Navigator.pop(sheetContext, _PhotoChoice.delete),
                ),
            ],
          ),
        ),
      ),
    );

    switch (choice) {
      case _PhotoChoice.gallery:
        bloc.add(const ProfilePhotoPickRequested(PhotoSource.gallery));
      case _PhotoChoice.camera:
        bloc.add(const ProfilePhotoPickRequested(PhotoSource.camera));
      case _PhotoChoice.delete:
        bloc.add(const ProfilePhotoDeleteRequested());
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final badge = (radius * 0.34).clamp(14.0, 22.0);

    return BlocConsumer<ProfilePhotoBloc, ProfilePhotoState>(
      listenWhen: (previous, current) =>
          previous.status != current.status &&
          (current.status == NetworkStatus.success ||
              current.status == NetworkStatus.failure),
      listener: (context, state) {
        final s = context.s;
        final text = state.status == NetworkStatus.success
            ? (state.action == ProfilePhotoAction.delete
                ? s.photoDeleted
                : s.photoUpdated)
            : s.message(state.errorMessage);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(text)));
      },
      builder: (context, state) {
        final preview = state.preview;

        return Semantics(
          button: true,
          label: context.s.changePhotoSemantics,
          child: GestureDetector(
            onTap: () => _openSheet(context),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                UserAvatar(
                  photo: photo,
                  initial: initial,
                  radius: radius,
                  color: color,
                ),
                // The picked photo shows at once while it uploads.
                if (preview != null)
                  Positioned.fill(
                    child: ClipOval(
                      child: Image.memory(preview.bytes, fit: BoxFit.cover),
                    ),
                  ),
                if (state.isBusy)
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.45),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: SizedBox(
                          width: radius * 0.6,
                          height: radius * 0.6,
                          child: const CircularProgressIndicator(
                            strokeWidth: 3,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                PositionedDirectional(
                  bottom: 0,
                  end: 0,
                  child: Container(
                    padding: EdgeInsets.all(badge * 0.4),
                    decoration: BoxDecoration(
                      color: colors.button,
                      shape: BoxShape.circle,
                      border: Border.all(color: colors.card, width: 3),
                    ),
                    child: Icon(
                      Icons.camera_alt_rounded,
                      size: badge,
                      color: colors.onButton,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SheetOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  const _SheetOption({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final tint = color ?? context.appColors.onSheet;

    return ListTile(
      contentPadding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      leading: Icon(icon, color: tint),
      title: Text(label, style: TextStyle(color: tint, fontSize: 15.h)),
      onTap: onTap,
    );
  }
}
