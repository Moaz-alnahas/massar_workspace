import 'package:flutter/material.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/config/app_config.dart';
import 'package:massar/app/core/di.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/screens/google_sign_in/widget/google_sign_in_button.dart';
import 'package:massar/app/screens/otp/view/otp_screen.dart';
import 'package:massar/app/screens/sign_up/bloc/sign_up_bloc.dart';
import 'package:massar/app/screens/sign_up/bloc/sign_up_event.dart';
import 'package:massar/app/screens/sign_up/bloc/sign_up_state.dart';
import 'package:massar/app/core/widget/auth_scaffold.dart';
import 'package:massar/app/core/widget/curtain_slide_route.dart';
import 'package:massar/app/core/widget/custom_text_input.dart';
import 'package:massar/app/core/widget/form_error_text.dart';
import 'package:massar/app/core/widget/primary_button.dart';

class SignUpScreen extends StatelessWidget {
  const SignUpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SignUpBloc>(
      create: (context) => locator<SignUpBloc>(),
      child: const SignUpView(),
    );
  }
}

class SignUpView extends StatefulWidget {
  const SignUpView({super.key});

  @override
  State<SignUpView> createState() => _SignUpViewState();
}

class _SignUpViewState extends State<SignUpView> {
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _submit() {
    context.read<SignUpBloc>().add(
          SignUpSubmittedEvent(
            identifier: _identifierController.text,
            password: _passwordController.text,
            confirmPassword: _confirmController.text,
          ),
        );
  }

  /// The code screen for the number or email the code was sent to.
  Future<void> _confirmCode(String phone, int expiresIn) async {
    final loggedIn = await Navigator.of(context).push(
      CurtainSlideRoute(page: OtpScreen(phone: phone, expiresIn: expiresIn)),
    );

    // Confirmed: this screen has nothing left to do either.
    if (loggedIn == true && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<SignUpBloc, SignUpState>(
      listenWhen: (previous, current) =>
          current.status == NetworkStatus.success &&
          previous.status != NetworkStatus.success,
      listener: (context, state) {
        final sentTo = state.verificationPhone;

        if (sentTo != null) _confirmCode(sentTo, state.expiresIn);
      },
      child: AuthScaffold(
        title: context.s.createAccount,
        children: [
          CustomTextInput(
            hint: context.s.phoneNumber,
            controller: _identifierController,
            keyboardType: TextInputType.phone,
          ),
          SizedBox(height: AppSpacing.md),
          CustomTextInput(
            hint: context.s.passwordMin,
            controller: _passwordController,
            isPassword: true,
          ),
          SizedBox(height: AppSpacing.md),
          CustomTextInput(
            hint: context.s.confirmPassword,
            controller: _confirmController,
            isPassword: true,
            onSubmitted: (_) => _submit(),
          ),
          SizedBox(height: AppSpacing.sm),
          Text(
            context.s.signUpHint,
            style: TextStyle(color: context.appColors.muted, fontSize: 12.h),
          ),
          BlocBuilder<SignUpBloc, SignUpState>(
            builder: (context, state) => FormErrorText(state.errorMessage),
          ),
          SizedBox(height: AppSpacing.xxl),
          BlocBuilder<SignUpBloc, SignUpState>(
            builder: (context, state) => PrimaryButton(
              label: context.s.signUp,
              isLoading: state.status == NetworkStatus.inProgress,
              onPressed: _submit,
            ),
          ),
          // No Syrian number: sign up with Google (no code needed).
          if (AppConfig.hasGoogleSignIn) ...[
            SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(child: Divider(color: context.appColors.muted)),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                  child: Text(
                    context.s.orDivider,
                    style: TextStyle(color: context.appColors.muted, fontSize: 13.h),
                  ),
                ),
                Expanded(child: Divider(color: context.appColors.muted)),
              ],
            ),
            SizedBox(height: AppSpacing.md),
            const GoogleSignInButton(),
          ],
          SizedBox(height: AppSpacing.md),
          Center(
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Text.rich(
                  TextSpan(
                    text: context.s.haveAccountQuestion,
                    style: TextStyle(color: context.appColors.muted, fontSize: 14.h),
                    children: [
                      TextSpan(
                        text: context.s.login,
                        style: TextStyle(
                          color: context.appColors.onSheet,
                          fontWeight: FontWeight.bold,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
