import 'package:flutter/material.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/di.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/screens/change_password/bloc/change_password_bloc.dart';
import 'package:massar/app/screens/change_password/bloc/change_password_event.dart';
import 'package:massar/app/screens/change_password/bloc/change_password_state.dart';
import 'package:massar/app/core/widget/auth_scaffold.dart';
import 'package:massar/app/core/widget/custom_text_input.dart';
import 'package:massar/app/core/widget/form_error_text.dart';
import 'package:massar/app/core/widget/primary_button.dart';
import 'package:massar/app/core/widget/helper_text.dart';

/// Current password + new password (twice). Pops with `true` once changed.
class ChangePasswordScreen extends StatelessWidget {
  const ChangePasswordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ChangePasswordBloc>(
      create: (_) => locator<ChangePasswordBloc>(),
      child: const ChangePasswordView(),
    );
  }
}

class ChangePasswordView extends StatefulWidget {
  const ChangePasswordView({super.key});

  @override
  State<ChangePasswordView> createState() => _ChangePasswordViewState();
}

class _ChangePasswordViewState extends State<ChangePasswordView> {
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _submit() {
    context.read<ChangePasswordBloc>().add(
          PasswordSubmittedEvent(
            currentPassword: _currentController.text,
            newPassword: _newController.text,
            confirmation: _confirmController.text,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ChangePasswordBloc, ChangePasswordState>(
      listenWhen: (previous, current) =>
          current.status == NetworkStatus.success &&
          previous.status != NetworkStatus.success,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.s.passwordChanged)));
        Navigator.pop(context, true);
      },
      child: AuthScaffold(
        title: context.s.changePassword,
        children: [
          CustomTextInput(
            hint: context.s.currentPassword,
            controller: _currentController,
            isPassword: true,
            textInputAction: TextInputAction.next,
          ),
          SizedBox(height: AppSpacing.md),
          CustomTextInput(
            hint: context.s.newPassword,
            controller: _newController,
            isPassword: true,
            textInputAction: TextInputAction.next,
          ),
          SizedBox(height: AppSpacing.md),
          CustomTextInput(
            hint: context.s.confirmNewPassword,
            controller: _confirmController,
            isPassword: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
          ),
          BlocBuilder<ChangePasswordBloc, ChangePasswordState>(
            builder: (context, state) => FormErrorText(state.errorMessage),
          ),
          SizedBox(height: AppSpacing.lg),
          HelperText(context.s.changePasswordHelp),
          SizedBox(height: AppSpacing.sm),
          BlocBuilder<ChangePasswordBloc, ChangePasswordState>(
            builder: (context, state) => PrimaryButton(
              label: context.s.save,
              isLoading: state.status == NetworkStatus.inProgress,
              onPressed: _submit,
            ),
          ),
          SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }
}
