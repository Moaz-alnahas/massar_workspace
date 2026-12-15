import 'package:flutter/material.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/bloc/app_bloc.dart';
import 'package:massar/app/core/bloc/app_event.dart';
import 'package:massar/app/core/di.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/screens/login/bloc/login_bloc.dart';
import 'package:massar/app/screens/login/bloc/login_event.dart';
import 'package:massar/app/screens/login/bloc/login_state.dart';
import 'package:massar/app/screens/login/widget/login_widget.dart';
import 'package:massar/app/screens/otp/view/otp_screen.dart';
import 'package:massar/app/screens/sign_up/view/sign_up_screen.dart';
import 'package:massar/app/core/widget/auth_scaffold.dart';
import 'package:massar/app/core/widget/custom_btn.dart';
import 'package:massar/app/core/widget/custom_text_input.dart';
import 'package:massar/app/core/widget/curtain_slide_route.dart';
import 'package:massar/app/core/widget/form_error_text.dart';
import 'package:massar/app/core/widget/primary_button.dart';
import 'package:massar/app/core/widget/helper_text.dart';

/// Google / Facebook buttons on the login screen (not wired up yet).
const bool _socialLoginEnabled = false;

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<LoginBloc>(
      create: (context) => locator<LoginBloc>(),
      child: const LoginView(),
    );
  }
}

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submitLogin() {
    context.read<LoginBloc>().add(
          LoginSubmittedEvent(
            identifier: _identifierController.text,
            password: _passwordController.text,
          ),
        );
  }

  Future<void> _openSignUp() async {
    final loggedIn = await Navigator.of(context).push(
      CurtainSlideRoute(page: const SignUpScreen()),
    );

    // Signed up and confirmed: this screen has nothing left to do.
    if (loggedIn == true && mounted) Navigator.pop(context, true);
  }

  Future<void> _openVerification(String phone) async {
    final loggedIn = await Navigator.of(context).push(
      CurtainSlideRoute(
        page: OtpScreen(phone: phone, sendCodeOnOpen: true),
      ),
    );

    if (loggedIn == true && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<LoginBloc, LoginState>(
      listenWhen: (previous, current) =>
          (current.status == NetworkStatus.success &&
              previous.status != NetworkStatus.success) ||
          (current.needsVerification && !previous.needsVerification),
      listener: (context, state) {
        if (state.status == NetworkStatus.success) {
          // Logged in: tell the app, then go back to where the user came from
          // (the screens listen to the app state, so they update by themselves).
          context.read<AppBloc>().add(LoginRequested());
          Navigator.pop(context, true);
        } else if (state.needsVerification && state.phone != null) {
          _openVerification(state.phone!);
        }
      },
      child: AuthScaffold(
        title: context.s.loginTitle,
        children: [
          CustomTextInput(
            hint: context.s.phoneOrEmail,
            controller: _identifierController,
            keyboardType: TextInputType.emailAddress,
          ),
          SizedBox(height: AppSpacing.md),
          CustomTextInput(
            hint: context.s.password,
            controller: _passwordController,
            isPassword: true,
          ),
          BlocBuilder<LoginBloc, LoginState>(
            builder: (context, state) => FormErrorText(state.errorMessage),
          ),
          SizedBox(height: AppSpacing.lg),
          HelperText(context.s.loginHelp),
          SizedBox(height: AppSpacing.sm),
          BlocBuilder<LoginBloc, LoginState>(
            builder: (context, state) => PrimaryButton(
              label: context.s.login,
              isLoading: state.status == NetworkStatus.inProgress,
              onPressed: _submitLogin,
            ),
          ),
          SizedBox(height: AppSpacing.md),
          Center(
            child: GestureDetector(
              onTap: _openSignUp,
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Text.rich(
                  TextSpan(
                    text: context.s.noAccountQuestion,
                    style: TextStyle(color: context.appColors.muted, fontSize: 14.h),
                    children: [
                      TextSpan(
                        text: context.s.signUp,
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
          // Google / Facebook sign-in is not built yet: the buttons did
          // nothing, which a store review counts as broken. Hidden until the
          // sign-in itself exists (then set `_socialLoginEnabled` to true).
          if (_socialLoginEnabled) ...[
            SizedBox(height: AppSpacing.md),
            Container(
              width: double.infinity,
              height: 1.5.h,
              decoration: BoxDecoration(
                color: context.appColors.onSheet,
                borderRadius: BorderRadius.circular(18.h),
              ),
            ),
            SizedBox(height: AppSpacing.xxl),
            CustomButton(
              backgroundColor: context.appColors.field,
              widget: loginGoogle(context),
              onPressed: () {},
            ),
            SizedBox(height: AppSpacing.lg),
            CustomButton(
              widget: loginFacebook(context),
              onPressed: () {},
              backgroundColor: const Color.fromARGB(255, 8, 122, 215),
            ),
          ],
          SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }
}
