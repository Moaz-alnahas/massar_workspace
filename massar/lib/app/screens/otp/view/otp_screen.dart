import 'package:flutter/material.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/bloc/app_bloc.dart';
import 'package:massar/app/core/bloc/app_event.dart';
import 'package:massar/app/core/auth/auth_service.dart';
import 'package:massar/app/core/di.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/screens/otp/bloc/otp_bloc.dart';
import 'package:massar/app/screens/otp/bloc/otp_event.dart';
import 'package:massar/app/screens/otp/bloc/otp_state.dart';
import 'package:massar/app/screens/otp/widget/otp_widget.dart';
import 'package:massar/app/screens/profile_setup/view/profile_setup_screen.dart';
import 'package:massar/app/core/widget/auth_scaffold.dart';
import 'package:massar/app/core/widget/curtain_slide_route.dart';
import 'package:massar/app/core/widget/form_error_text.dart';
import 'package:massar/app/core/widget/primary_button.dart';

/// Asks for the code sent to [phone]: a phone number (code on WhatsApp) or
/// an email address (code by email). Pops with `true` once it is confirmed
/// and the user is logged in.
class OtpScreen extends StatelessWidget {
  final String phone;

  /// How long the code that was just sent stays valid.
  final int expiresIn;

  /// True when no code is on its way yet, so one must be requested on open.
  final bool sendCodeOnOpen;

  const OtpScreen({
    super.key,
    required this.phone,
    this.expiresIn = 60,
    this.sendCodeOnOpen = false,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider<OtpBloc>(
      create: (context) => locator<OtpBloc>(param1: phone)
        ..add(OtpStartedEvent(expiresIn: expiresIn, sendCode: sendCodeOnOpen)),
      child: OtpView(phone: phone),
    );
  }
}

class OtpView extends StatefulWidget {
  final String phone;

  const OtpView({super.key, required this.phone});

  @override
  State<OtpView> createState() => _OtpViewState();
}

class _OtpViewState extends State<OtpView> {
  final _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    context.read<OtpBloc>().add(OtpSubmittedEvent(_codeController.text));
  }

  /// The number is confirmed and the user is signed in. A new account first
  /// picks a name and photo; then the app is told, and `true` goes back so
  /// the screens underneath close too.
  Future<void> _onConfirmed(OtpState state) async {
    final navigator = Navigator.of(context);
    final appBloc = context.read<AppBloc>();

    // An email sign-up has a name made from the address but no photo yet,
    // so it gets the same "complete your profile" step.
    if (state.needsProfileSetup || _isEmail) {
      await navigator.push(CurtainSlideRoute(page: const ProfileSetupScreen()));
    }

    appBloc.add(LoginRequested());
    if (mounted) navigator.pop(true);
  }

  bool get _isEmail => isEmailIdentifier(widget.phone);

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return BlocListener<OtpBloc, OtpState>(
      listenWhen: (previous, current) =>
          current.status == NetworkStatus.success &&
          previous.status != NetworkStatus.success,
      listener: (context, state) => _onConfirmed(state),
      child: AuthScaffold(
        title: _isEmail ? context.s.verifyEmail : context.s.verifyNumber,
        children: [
          Center(
            child: Container(
              width: 72.h,
              height: 72.h,
              decoration:
                  BoxDecoration(color: colors.field, shape: BoxShape.circle),
              child: Icon(
                _isEmail
                    ? Icons.mark_email_read_outlined
                    : Icons.mark_chat_read_outlined,
                size: 34.h,
                color: colors.onSheet,
              ),
            ),
          ),
          SizedBox(height: AppSpacing.md),
          Text(
            _isEmail ? context.s.codeSentToEmail : context.s.codeSentTo,
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.muted, fontSize: 14.h),
          ),
          SizedBox(height: AppSpacing.sm),
          Center(
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: colors.field,
                borderRadius: BorderRadius.circular(20.h),
              ),
              child: Text(
                _isEmail ? widget.phone : formatPhone(widget.phone),
                textDirection: TextDirection.ltr,
                style: TextStyle(
                  color: colors.onSheet,
                  fontSize: 17.h,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          SizedBox(height: AppSpacing.xl),
          BlocBuilder<OtpBloc, OtpState>(
            buildWhen: (previous, current) =>
                (previous.errorMessage != null) !=
                (current.errorMessage != null),
            builder: (context, state) => OtpCodeInput(
              controller: _codeController,
              hasError: state.errorMessage != null,
              onSubmitted: (_) => _submit(),
              onEdited: () =>
                  context.read<OtpBloc>().add(const OtpCodeEditedEvent()),
              // The last digit sends the code; Verify is there as well.
              onCompleted: (_) => _submit(),
            ),
          ),
          BlocBuilder<OtpBloc, OtpState>(
            buildWhen: (previous, current) =>
                previous.errorMessage != current.errorMessage,
            builder: (context, state) =>
                FormErrorText(state.errorMessage, centered: true),
          ),
          SizedBox(height: AppSpacing.lg),
          BlocBuilder<OtpBloc, OtpState>(
            buildWhen: (previous, current) =>
                previous.expiresAt != current.expiresAt ||
                previous.resendAvailableAt != current.resendAvailableAt ||
                previous.isResending != current.isResending,
            builder: (context, state) {
              final bloc = context.read<OtpBloc>();

              return OtpCountdown(
                expiresAt: state.expiresAt,
                now: bloc.now,
                builder: (context, remaining) => _CodeTimer(
                  remaining: remaining,
                  untilResend: state.resendAvailableAt?.difference(bloc.now()),
                  isResending: state.isResending,
                  onResend: () => bloc.add(OtpResendRequestedEvent()),
                ),
              );
            },
          ),
          SizedBox(height: AppSpacing.md),
          BlocBuilder<OtpBloc, OtpState>(
            buildWhen: (previous, current) => previous.status != current.status,
            builder: (context, state) => PrimaryButton(
              label: context.s.verify,
              isLoading: state.status == NetworkStatus.inProgress,
              onPressed: _submit,
            ),
          ),
        ],
      ),
    );
  }
}

/// How long the code is still valid, and the "Resend code" link under it.
class _CodeTimer extends StatelessWidget {
  /// Time left before the code stops working; zero once it has.
  final Duration remaining;

  /// Time until "Resend code" unlocks; null until a code is known, zero or
  /// negative once it has unlocked.
  final Duration? untilResend;

  final bool isResending;
  final VoidCallback onResend;

  const _CodeTimer({
    required this.remaining,
    required this.untilResend,
    required this.isResending,
    required this.onResend,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final s = context.s;

    final expired = remaining == Duration.zero;
    final showExpired = expired && !isResending;
    final waitLeft = untilResend;
    final cooledDown = waitLeft != null && waitLeft <= Duration.zero;
    final canResend = (expired || cooledDown) && !isResending;

    final status = isResending
        ? s.sendingNewCode
        : expired
            ? s.codeExpired
            : s.codeValidFor(formatRemaining(remaining));

    final resendLabel =
        (waitLeft == null || canResend || isResending || expired)
            ? s.resendCode
            : s.resendIn(formatRemaining(waitLeft));

    return Column(
      children: [
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: showExpired
                ? colors.error.withValues(alpha: 0.1)
                : colors.field,
            borderRadius: BorderRadius.circular(20.h),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                showExpired ? Icons.timer_off_outlined : Icons.timer_outlined,
                size: 16.h,
                color: showExpired ? colors.error : colors.muted,
              ),
              SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  status,
                  style: TextStyle(
                    color: showExpired ? colors.error : colors.muted,
                    fontSize: 13.h,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: AppSpacing.xs),
        GestureDetector(
          onTap: canResend ? onResend : null,
          child: Padding(
            padding: EdgeInsets.symmetric(
              vertical: AppSpacing.xs,
              horizontal: AppSpacing.sm,
            ),
            child: Text(
              resendLabel,
              style: TextStyle(
                color: canResend
                    ? colors.onSheet
                    : colors.muted.withValues(alpha: 0.6),
                fontSize: 14.h,
                fontWeight: FontWeight.bold,
                decoration: canResend ? TextDecoration.underline : null,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
