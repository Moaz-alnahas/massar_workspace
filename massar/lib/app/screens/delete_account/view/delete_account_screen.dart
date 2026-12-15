import 'package:flutter/material.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/bloc/app_bloc.dart';
import 'package:massar/app/core/bloc/app_event.dart';
import 'package:massar/app/core/di.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/screens/delete_account/bloc/delete_account_bloc.dart';
import 'package:massar/app/screens/delete_account/bloc/delete_account_event.dart';
import 'package:massar/app/screens/delete_account/bloc/delete_account_state.dart';
import 'package:massar/app/core/widget/auth_scaffold.dart';
import 'package:massar/app/core/widget/custom_text_input.dart';
import 'package:massar/app/core/widget/form_error_text.dart';
import 'package:massar/app/core/widget/primary_button.dart';

/// Deletes the signed-in account (Google Play requires this inside the app).
/// Asks for the password, then once more "for good?". Pops with `true` once
/// the account is gone and the user is signed out.
class DeleteAccountScreen extends StatelessWidget {
  const DeleteAccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<DeleteAccountBloc>(
      create: (_) => locator<DeleteAccountBloc>(),
      child: const DeleteAccountView(),
    );
  }
}

class DeleteAccountView extends StatefulWidget {
  const DeleteAccountView({super.key});

  @override
  State<DeleteAccountView> createState() => _DeleteAccountViewState();
}

class _DeleteAccountViewState extends State<DeleteAccountView> {
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    final bloc = context.read<DeleteAccountBloc>();

    // Nothing to confirm yet: let the bloc say what is missing.
    if (_passwordController.text.isEmpty) {
      bloc.add(DeleteAccountSubmittedEvent(_passwordController.text));
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final s = dialogContext.s;
        final colors = dialogContext.appColors;

        return AlertDialog(
          title: Text(s.deleteAccount),
          content: Text(s.deleteAccountQuestion),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(s.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(s.delete, style: TextStyle(color: colors.error)),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      bloc.add(DeleteAccountSubmittedEvent(_passwordController.text));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return BlocListener<DeleteAccountBloc, DeleteAccountState>(
      listenWhen: (previous, current) =>
          current.status == NetworkStatus.success &&
          previous.status != NetworkStatus.success,
      listener: (context, state) {
        // The server deleted it and the saved session is gone: tell the app
        // (it shows the signed-out screens), say so, and leave.
        context.read<AppBloc>().add(LogoutRequested());
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(context.s.accountDeleted)));
        Navigator.pop(context, true);
      },
      child: AuthScaffold(
        title: context.s.deleteAccount,
        children: [
          Container(
            padding: EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: colors.error.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14.h),
              border: Border.all(color: colors.error.withValues(alpha: 0.4)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.warning_amber_rounded, color: colors.error, size: 24.h),
                SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    context.s.deleteAccountWarning,
                    style: TextStyle(color: colors.onSheet, fontSize: 13.h),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: AppSpacing.lg),
          CustomTextInput(
            hint: context.s.currentPassword,
            controller: _passwordController,
            isPassword: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
          ),
          BlocBuilder<DeleteAccountBloc, DeleteAccountState>(
            builder: (context, state) => FormErrorText(state.errorMessage),
          ),
          SizedBox(height: AppSpacing.xxl),
          BlocBuilder<DeleteAccountBloc, DeleteAccountState>(
            builder: (context, state) => PrimaryButton(
              label: context.s.deleteMyAccount,
              destructive: true,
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
