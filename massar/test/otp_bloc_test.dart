import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:massar/app/core/auth/otp_challenge.dart';
import 'package:massar/app/core/network/dio_service.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/core/secure_storage/secure_storage.dart';
import 'package:massar/app/screens/otp/bloc/otp_bloc.dart';
import 'package:massar/app/screens/otp/bloc/otp_event.dart';
import 'package:massar/app/screens/otp/bloc/otp_state.dart';

import 'helpers/app_test_helpers.dart';

void main() {
  late FakeAuthRepository repo;
  late OtpBloc bloc;
  late DateTime clock;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    clock = DateTime(2026, 10, 31, 12, 0, 0);
    repo = FakeAuthRepository();
    bloc = OtpBloc(
      authRepository: repo,
      phone: '963981174823',
      now: () => clock,
    );
  });

  tearDown(() => bloc.close());

  Future<OtpState> settled(bool Function(OtpState) test) =>
      bloc.stream.firstWhere(test).timeout(const Duration(seconds: 2));

  test('opening after sign-up: the code expires one lifetime from now', () async {
    bloc.add(const OtpStartedEvent(expiresIn: 60));
    final state = await settled((s) => s.expiresAt != null);

    expect(state.expiresAt, clock.add(const Duration(seconds: 60)));
    expect(repo.resendCalls, isEmpty, reason: 'a code is already on its way');
  });

  test('resending unlocks 60 seconds after sending, or at expiry if sooner',
      () async {
    bloc.add(const OtpStartedEvent(expiresIn: 300));
    var state = await settled((s) => s.expiresAt != null);
    expect(state.expiresAt, clock.add(const Duration(seconds: 300)));
    expect(state.resendAvailableAt, clock.add(OtpBloc.resendCooldown));

    repo.onResend = (phone) async => OtpChallenge(phone: phone, expiresIn: 30);
    bloc.add(OtpResendRequestedEvent());
    state = await settled((s) => s.expiresAt == clock.add(const Duration(seconds: 30)));
    expect(state.resendAvailableAt, clock.add(const Duration(seconds: 30)),
        reason: 'a code that lives 30 s cannot lock resending for 60 s');
  });

  test('opening from a login with an unconfirmed number requests a code',
      () async {
    repo.onResend = (phone) async => OtpChallenge(phone: phone, expiresIn: 60);

    bloc.add(const OtpStartedEvent(sendCode: true));
    final state = await settled((s) => s.expiresAt != null && !s.isResending);

    expect(repo.resendCalls, ['963981174823']);
    expect(state.expiresAt, clock.add(const Duration(seconds: 60)));
  });

  test('a code that is not 6 digits is refused locally', () async {
    bloc.add(const OtpSubmittedEvent('12ab'));
    final state = await settled((s) => s.status.isFailure);

    expect(state.errorMessage, 'Enter the 6-digit code');
    expect(repo.verifyCalls, isEmpty);
  });

  test('the right code: success, and the session is saved', () async {
    bloc.add(const OtpSubmittedEvent('482913'));
    final state = await settled((s) => s.status.isSuccess);

    expect(repo.verifyCalls.single, (phone: '963981174823', code: '482913'));
    expect(state.errorMessage, isNull);
    expect(await secureStorage.getToken(), 'token-phone');
    expect(await secureStorage.getLoggedIn(), isTrue);
    expect(await secureStorage.getUser(), contains('963981174823'));
  });

  test('a wrong or expired code shows the server message and saves nothing',
      () async {
    repo.onVerify = (_, __) async =>
        throw const ApiException('The code has expired. Request a new one.',
            statusCode: 422);

    bloc.add(const OtpSubmittedEvent('482913'));
    final state = await settled((s) => s.status.isFailure);

    expect(state.errorMessage, 'The code has expired. Request a new one.');
    expect(await secureStorage.getToken(), isNull);
  });

  test('a rejected code can be retried', () async {
    repo.onVerify = (_, __) async => throw Exception('The code is incorrect.');
    bloc.add(const OtpSubmittedEvent('000000'));
    await settled((s) => s.status.isFailure);

    repo.onVerify = FakeAuthRepository().onVerify;
    bloc.add(const OtpSubmittedEvent('482913'));
    final state = await settled((s) => s.status.isSuccess);

    expect(state.errorMessage, isNull);
  });

  group('resend', () {
    test('restarts the lifetime from the current time and clears the error',
        () async {
      bloc.add(const OtpStartedEvent(expiresIn: 60));
      await settled((s) => s.expiresAt != null);

      clock = clock.add(const Duration(seconds: 61));
      bloc.add(OtpResendRequestedEvent());
      final state = await settled((s) => !s.isResending && repo.resendCalls.isNotEmpty);

      expect(state.expiresAt, clock.add(const Duration(seconds: 60)));
      expect(state.errorMessage, isNull);
    });

    test('is ignored while a request is already in flight', () async {
      final gate = Completer<OtpChallenge>();
      repo.onResend = (_) => gate.future;

      bloc.add(OtpResendRequestedEvent());
      bloc.add(OtpResendRequestedEvent());
      bloc.add(OtpResendRequestedEvent());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(repo.resendCalls, hasLength(1));
      gate.complete(const OtpChallenge(phone: '963981174823', expiresIn: 60));
    });

    test('a failure (e.g. too many codes) is reported and can be retried',
        () async {
      repo.onResend = (_) async => throw const ApiException(
          'Too many codes requested for this number. Try again later.',
          statusCode: 429);

      bloc.add(OtpResendRequestedEvent());
      final state = await settled((s) => s.errorMessage != null);

      expect(state.errorMessage,
          'Too many codes requested for this number. Try again later.');
      expect(state.isResending, isFalse);
      expect(state.status, NetworkStatus.failure);
    });
  });
}
