import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/auth/auth_repository.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/core/secure_storage/secure_storage.dart';
import 'package:massar/app/screens/otp/bloc/otp_event.dart';
import 'package:massar/app/screens/otp/bloc/otp_state.dart';

class OtpBloc extends Bloc<OtpEvent, OtpState> {
  final AuthRepository _authRepository;
  final String phone;

  /// How long after a code is sent "Resend code" becomes available.
  static const resendCooldown = Duration(seconds: 60);

  /// The clock. Injectable so the timing can be tested.
  final DateTime Function() now;

  OtpBloc({
    required AuthRepository authRepository,
    required this.phone,
    DateTime Function()? now,
  })  : _authRepository = authRepository,
        now = now ?? DateTime.now,
        super(const OtpState()) {
    on<OtpStartedEvent>(otpStartedEvent);
    on<OtpSubmittedEvent>(otpSubmittedEvent);
    on<OtpResendRequestedEvent>(otpResendRequestedEvent);
    on<OtpCodeEditedEvent>((event, emit) {
      if (state.errorMessage != null && state.status != NetworkStatus.inProgress) {
        emit(state.copyWith(status: NetworkStatus.initial, clearError: true));
      }
    });
  }

  Future<void> otpStartedEvent(
      OtpStartedEvent event, Emitter<OtpState> emit) async {
    if (event.sendCode) {
      await _requestNewCode(emit);
      return;
    }

    emit(_withCodeTimes(state, event.expiresIn));
  }

  /// [expiresIn] seconds of validity from now; resending unlocks after
  /// [resendCooldown], or when the code expires if that comes first.
  OtpState _withCodeTimes(OtpState from, int expiresIn) {
    final sentAt = now();
    final cooldown = expiresIn < resendCooldown.inSeconds
        ? Duration(seconds: expiresIn)
        : resendCooldown;

    return from.copyWith(
      expiresAt: sentAt.add(Duration(seconds: expiresIn)),
      resendAvailableAt: sentAt.add(cooldown),
    );
  }

  Future<void> otpSubmittedEvent(
      OtpSubmittedEvent event, Emitter<OtpState> emit) async {
    // The code can be sent by typing the last digit and by the button.
    if (state.status == NetworkStatus.inProgress) return;

    final code = event.code.trim();

    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      emit(state.copyWith(
        status: NetworkStatus.failure,
        errorMessage: "Enter the 6-digit code",
      ));
      return;
    }

    emit(state.copyWith(status: NetworkStatus.inProgress, clearError: true));

    try {
      final (token, user) = await _authRepository.verifyOtp(phone, code);

      await secureStorage.saveSession(token, user);

      emit(state.copyWith(
        status: NetworkStatus.success,
        needsProfileSetup: user.hasPlaceholderName,
        clearError: true,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: NetworkStatus.failure,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }

  Future<void> otpResendRequestedEvent(
      OtpResendRequestedEvent event, Emitter<OtpState> emit) async {
    if (state.isResending || state.status == NetworkStatus.inProgress) return;

    await _requestNewCode(emit);
  }

  Future<void> _requestNewCode(Emitter<OtpState> emit) async {
    emit(state.copyWith(
      isResending: true,
      status: NetworkStatus.initial,
      clearError: true,
    ));

    try {
      final challenge = await _authRepository.resendOtp(phone);

      emit(_withCodeTimes(
        state.copyWith(isResending: false),
        challenge.expiresIn,
      ));
    } catch (e) {
      emit(state.copyWith(
        isResending: false,
        status: NetworkStatus.failure,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }
}
