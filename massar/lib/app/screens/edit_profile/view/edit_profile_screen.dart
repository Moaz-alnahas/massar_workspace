import 'package:flutter/material.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/di.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/screens/edit_profile/bloc/edit_profile_bloc.dart';
import 'package:massar/app/screens/edit_profile/bloc/edit_profile_event.dart';
import 'package:massar/app/screens/edit_profile/bloc/edit_profile_state.dart';
import 'package:massar/app/core/widget/auth_scaffold.dart';
import 'package:massar/app/core/widget/custom_text_input.dart';
import 'package:massar/app/core/widget/form_error_text.dart';
import 'package:massar/app/core/widget/primary_button.dart';
import 'package:massar/app/core/widget/helper_text.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/screens/profile/bloc/profile_bloc.dart';
import 'package:massar/app/screens/profile/bloc/profile_event.dart';
import 'package:massar/app/screens/profile/bloc/profile_state.dart';
import 'package:massar/app/screens/profile_photo/widget/editable_avatar.dart';

/// Change the name shown on the Profile tab. Pops with `true` once saved.
class EditProfileScreen extends StatelessWidget {
  final String initialName;

  const EditProfileScreen({super.key, this.initialName = ''});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<EditProfileBloc>(create: (_) => locator<EditProfileBloc>()),
        // The header avatar: the saved user, refreshed when the photo changes.
        BlocProvider<ProfileBloc>(
          create: (_) => locator<ProfileBloc>()..add(const ProfileLoadedEvent()),
        ),
      ],
      child: EditProfileView(initialName: initialName),
    );
  }
}

class EditProfileView extends StatefulWidget {
  final String initialName;

  const EditProfileView({super.key, this.initialName = ''});

  @override
  State<EditProfileView> createState() => _EditProfileViewState();
}

class _EditProfileViewState extends State<EditProfileView> {
  late final TextEditingController _nameController =
      TextEditingController(text: widget.initialName);

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _submit() {
    context.read<EditProfileBloc>().add(NameSubmittedEvent(_nameController.text));
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<EditProfileBloc, EditProfileState>(
      listenWhen: (previous, current) =>
          current.status == NetworkStatus.success &&
          previous.status != NetworkStatus.success,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.s.nameUpdated)));
        Navigator.pop(context, true);
      },
      child: AuthScaffold(
        title: context.s.editProfile,
        children: [
          Center(
            child: BlocBuilder<ProfileBloc, ProfileState>(
              builder: (context, profile) => EditableAvatar(
                photo: profile.imageUrl,
                initial: profile.initial,
                radius: 48,
                color: context.appColors.onScreen,
              ),
            ),
          ),
          SizedBox(height: AppSpacing.xs),
          HelperText(context.s.changePhotoHelp, center: true),
          SizedBox(height: AppSpacing.lg),
          CustomTextInput(
            hint: context.s.nameHint,
            controller: _nameController,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
          ),
          BlocBuilder<EditProfileBloc, EditProfileState>(
            builder: (context, state) => FormErrorText(state.errorMessage),
          ),
          SizedBox(height: AppSpacing.lg),
          HelperText(context.s.editProfileHelp),
          SizedBox(height: AppSpacing.sm),
          BlocBuilder<EditProfileBloc, EditProfileState>(
            builder: (context, state) => PrimaryButton(
              label: context.s.save,
              isLoading: state.status == NetworkStatus.inProgress,
              onPressed: _submit,
            ),
          ),
        ],
      ),
    );
  }
}
