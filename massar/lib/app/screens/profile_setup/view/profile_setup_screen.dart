import 'dart:convert';
import 'package:massar/app/core/resource/app_spacing.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/auth/auth_user.dart';
import 'package:massar/app/core/di.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/media/photo_picker.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/secure_storage/secure_storage.dart';
import 'package:massar/app/screens/edit_profile/bloc/edit_profile_bloc.dart';
import 'package:massar/app/screens/edit_profile/bloc/edit_profile_event.dart';
import 'package:massar/app/screens/edit_profile/bloc/edit_profile_state.dart';
import 'package:massar/app/core/widget/auth_scaffold.dart';
import 'package:massar/app/core/widget/form_error_text.dart';
import 'package:massar/app/core/widget/primary_button.dart';
import 'package:massar/app/core/widget/custom_text_input.dart';

/// Shown right after sign-up: the new user picks a name and, optionally, a
/// photo. Pops with `true` once saved; the back arrow leaves it for later
/// (the account already exists and is signed in).
class ProfileSetupScreen extends StatelessWidget {
  const ProfileSetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<EditProfileBloc>(
      create: (_) => locator<EditProfileBloc>(),
      child: const ProfileSetupView(),
    );
  }
}

enum _PhotoAction { gallery, camera, remove }

class ProfileSetupView extends StatefulWidget {
  const ProfileSetupView({super.key});

  @override
  State<ProfileSetupView> createState() => _ProfileSetupViewState();
}

class _ProfileSetupViewState extends State<ProfileSetupView> {
  final _nameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _prefillName();
  }

  /// Email accounts already have a name made from the address: offer it.
  /// Phone accounts only have a stand-in name, so the field stays empty.
  Future<void> _prefillName() async {
    try {
      final saved = await secureStorage.getUser();
      if (saved == null || !mounted) return;

      final user = AuthUser.fromJson(Map<String, dynamic>.from(jsonDecode(saved)));
      if (!user.hasPlaceholderName && _nameController.text.isEmpty) {
        _nameController.text = user.name;
      }
    } catch (_) {
      // No saved user: the field just starts empty.
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    context.read<EditProfileBloc>().add(NameSubmittedEvent(_nameController.text));
  }

  Future<void> _choosePhoto() async {
    FocusScope.of(context).unfocus();

    final bloc = context.read<EditProfileBloc>();
    final colors = context.appColors;
    final s = context.s;
    final hasPhoto = bloc.state.photo != null;

    final action = await showModalBottomSheet<_PhotoAction>(
      context: context,
      backgroundColor: colors.sheet,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.h)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _PhotoOption(
                icon: Icons.photo_library_outlined,
                label: s.chooseFromGallery,
                onTap: () => Navigator.pop(sheetContext, _PhotoAction.gallery),
              ),
              if (bloc.supportsCamera)
                _PhotoOption(
                  icon: Icons.photo_camera_outlined,
                  label: s.takePhoto,
                  onTap: () => Navigator.pop(sheetContext, _PhotoAction.camera),
                ),
              if (hasPhoto)
                _PhotoOption(
                  icon: Icons.delete_outline_rounded,
                  label: s.removePhoto,
                  color: colors.error,
                  onTap: () => Navigator.pop(sheetContext, _PhotoAction.remove),
                ),
            ],
          ),
        ),
      ),
    );

    switch (action) {
      case _PhotoAction.gallery:
        bloc.add(const PhotoPickRequestedEvent(PhotoSource.gallery));
      case _PhotoAction.camera:
        bloc.add(const PhotoPickRequestedEvent(PhotoSource.camera));
      case _PhotoAction.remove:
        bloc.add(const PhotoRemovedEvent());
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return BlocListener<EditProfileBloc, EditProfileState>(
      listenWhen: (previous, current) =>
          current.status == NetworkStatus.success &&
          previous.status != NetworkStatus.success,
      listener: (context, state) => Navigator.pop(context, true),
      child: AuthScaffold(
        title: context.s.completeProfile,
        children: [
          Center(
            child: BlocBuilder<EditProfileBloc, EditProfileState>(
              buildWhen: (previous, current) => previous.photo != current.photo,
              builder: (context, state) => _AvatarPicker(
                photo: state.photo,
                onTap: _choosePhoto,
              ),
            ),
          ),
          SizedBox(height: AppSpacing.sm),
          Center(
            child: BlocBuilder<EditProfileBloc, EditProfileState>(
              buildWhen: (previous, current) => previous.photo != current.photo,
              builder: (context, state) => Column(
                children: [
                  Text(
                    state.photo == null ? context.s.addPhoto : context.s.changePhoto,
                    style: TextStyle(
                      color: colors.onSheet,
                      fontSize: 15.h,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (state.photo == null)
                    Text(
                      context.s.optional,
                      style: TextStyle(color: colors.muted, fontSize: 12.h),
                    ),
                ],
              ),
            ),
          ),
          SizedBox(height: AppSpacing.lg),
          Text(
            context.s.completeProfileHint,
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.muted, fontSize: 13.h),
          ),
          SizedBox(height: AppSpacing.md),
          CustomTextInput(
            hint: context.s.nameHint,
            controller: _nameController,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
          ),
          BlocBuilder<EditProfileBloc, EditProfileState>(
            buildWhen: (previous, current) =>
                previous.errorMessage != current.errorMessage,
            builder: (context, state) => FormErrorText(state.errorMessage),
          ),
          SizedBox(height: AppSpacing.xxl),
          BlocBuilder<EditProfileBloc, EditProfileState>(
            buildWhen: (previous, current) => previous.status != current.status,
            builder: (context, state) => PrimaryButton(
              label: context.s.continueLabel,
              isLoading: state.status == NetworkStatus.inProgress,
              onPressed: _submit,
            ),
          ),
        ],
      ),
    );
  }
}

/// The round photo with a camera badge; tapping it opens the chooser.
class _AvatarPicker extends StatelessWidget {
  final PickedPhoto? photo;
  final VoidCallback onTap;

  const _AvatarPicker({required this.photo, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final picked = photo;

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        children: [
          CircleAvatar(
            radius: 56.h,
            backgroundColor: colors.field,
            backgroundImage: picked == null ? null : MemoryImage(picked.bytes),
            child: picked == null
                ? Icon(Icons.person_rounded, size: 60.h, color: colors.muted)
                : null,
          ),
          PositionedDirectional(
            bottom: 0,
            end: 0,
            child: Container(
              padding: EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: colors.button,
                shape: BoxShape.circle,
                border: Border.all(color: colors.sheet, width: 3),
              ),
              child: Icon(
                Icons.camera_alt_rounded,
                size: 18.h,
                color: colors.onButton,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  const _PhotoOption({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final tint = color ?? context.appColors.onSheet;

    return ListTile(
      leading: Icon(icon, color: tint),
      title: Text(label, style: TextStyle(color: tint, fontSize: 15.h)),
      onTap: onTap,
    );
  }
}
