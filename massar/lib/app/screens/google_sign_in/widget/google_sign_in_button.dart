import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/bloc/app_bloc.dart';
import 'package:massar/app/core/bloc/app_event.dart';
import 'package:massar/app/core/di.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/widget/curtain_slide_route.dart';
import 'package:massar/app/core/widget/custom_btn.dart';
import 'package:massar/app/core/widget/form_error_text.dart';
import 'package:massar/app/screens/google_sign_in/bloc/google_sign_in_bloc.dart';
import 'package:massar/app/screens/google_sign_in/bloc/google_sign_in_event.dart';
import 'package:massar/app/screens/google_sign_in/bloc/google_sign_in_state.dart';
import 'package:massar/app/screens/login/widget/login_widget.dart';
import 'package:massar/app/screens/profile_setup/view/profile_setup_screen.dart';

/// "Continue with Google" on the login and sign-up screens. Once signed in,
/// a new account picks a name and photo, the app is told, and the screen
/// it sits on closes with `true` (so the screens under it close too).
class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<GoogleSignInBloc>(
      create: (_) => locator<GoogleSignInBloc>(),
      child: const _GoogleSignInButtonView(),
    );
  }
}

class _GoogleSignInButtonView extends StatelessWidget {
  const _GoogleSignInButtonView();

  Future<void> _onSignedIn(BuildContext context, GoogleSignInState state) async {
    final navigator = Navigator.of(context);
    final appBloc = context.read<AppBloc>();

    if (state.isNewAccount) {
      await navigator.push(CurtainSlideRoute(page: const ProfileSetupScreen()));
    }

    appBloc.add(LoginRequested());
    if (context.mounted) navigator.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<GoogleSignInBloc, GoogleSignInState>(
      listenWhen: (previous, current) =>
          current.status == NetworkStatus.success &&
          previous.status != NetworkStatus.success,
      listener: _onSignedIn,
      builder: (context, state) {
        final busy = state.status == NetworkStatus.inProgress;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CustomButton(
              key: const Key('google-sign-in'),
              backgroundColor: context.appColors.field,
              widget: loginGoogle(context),
              isLoading: busy,
              onPressed: () => context
                  .read<GoogleSignInBloc>()
                  .add(const GoogleSignInRequestedEvent()),
            ),
            FormErrorText(state.errorMessage, centered: true),
          ],
        );
      },
    );
  }
}
