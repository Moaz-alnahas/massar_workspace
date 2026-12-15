import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:massar/app/core/auth/otp_challenge.dart';
import 'package:massar/app/core/network/dio_service.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/core/secure_storage/secure_storage.dart';
import 'package:massar/app/screens/sign_up/bloc/sign_up_bloc.dart';
import 'package:massar/app/screens/sign_up/bloc/sign_up_event.dart';

import 'helpers/app_test_helpers.dart';

void main() {
  late FakeAuthRepository repo;
  late SignUpBloc bloc;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    repo = FakeAuthRepository();
    bloc = SignUpBloc(authRepository: repo);
  });

  tearDown(() => bloc.close());

  /// [confirm] is what goes in "confirm password"; by default the same.
  Future<void> submit(String identifier, String password,
      {String? confirm}) async {
    bloc.add(SignUpSubmittedEvent(
      identifier: identifier,
      password: password,
      confirmPassword: confirm ?? password,
    ));
    await bloc.stream.firstWhere((s) => !s.status.isInProgress);
  }

  test('empty fields fail locally', () async {
    await submit('', '');

    expect(bloc.state.status, NetworkStatus.failure);
    expect(bloc.state.errorMessage,
        'Please enter your phone number or email, and password');
    expect(repo.registerEmailCalls, isEmpty);
    expect(repo.registerPhoneCalls, isEmpty);
  });

  test('a short password fails locally (the API needs 6+)', () async {
    await submit('0981174823', '12345');

    expect(bloc.state.status, NetworkStatus.failure);
    expect(bloc.state.errorMessage, 'Password must be at least 6 characters');
    expect(repo.registerPhoneCalls, isEmpty);
  });

  group('confirm password', () {
    test('a different confirmation fails locally and nothing is sent', () async {
      await submit('0981174823', 'secret1', confirm: 'secret2');

      expect(bloc.state.status, NetworkStatus.failure);
      expect(bloc.state.errorMessage, 'The passwords do not match');
      expect(repo.registerPhoneCalls, isEmpty);
      expect(repo.registerEmailCalls, isEmpty);
    });

    test('an empty confirmation does not match either', () async {
      await submit('jane@example.com', 'secret1', confirm: '');

      expect(bloc.state.errorMessage, 'The passwords do not match');
      expect(repo.registerEmailCalls, isEmpty);
    });

    test('the match is exact: case counts', () async {
      await submit('jane@example.com', 'Secret1', confirm: 'secret1');

      expect(bloc.state.errorMessage, 'The passwords do not match');
      expect(repo.registerEmailCalls, isEmpty);
    });

    test('the match is exact: a trailing space counts', () async {
      await submit('jane@example.com', 'secret1', confirm: 'secret1 ');

      expect(bloc.state.errorMessage, 'The passwords do not match');
      expect(repo.registerEmailCalls, isEmpty);
    });

    test('empty fields and short passwords are still reported first', () async {
      await submit('', '', confirm: 'x');
      expect(bloc.state.errorMessage,
          'Please enter your phone number or email, and password');

      await submit('0981174823', '12345', confirm: '1234');
      expect(bloc.state.errorMessage, 'Password must be at least 6 characters');
    });

    test('a matching confirmation goes through', () async {
      await submit('0981174823', 'secret1', confirm: 'secret1');

      expect(bloc.state.status, NetworkStatus.success);
      expect(repo.registerPhoneCalls.single.password, 'secret1');
    });
  });

  group('phone number', () {
    test('success hands over the number and lifetime, and does NOT log in',
        () async {
      repo.onRegisterPhone = (_, __) async =>
          const OtpChallenge(phone: '963981174823', expiresIn: 60);

      await submit('0981174823', 'secret1');

      expect(repo.registerPhoneCalls.single.phone, '0981174823');
      expect(repo.registerEmailCalls, isEmpty);
      expect(bloc.state.status, NetworkStatus.success);
      expect(bloc.state.verificationPhone, '963981174823');
      expect(bloc.state.expiresIn, 60);
      expect(await secureStorage.getToken(), isNull,
          reason: 'not logged in until the code is confirmed');
      expect(await secureStorage.getLoggedIn(), isFalse);
    });

    test('a number that is already registered shows the server message',
        () async {
      repo.onRegisterPhone = (_, __) async =>
          throw const ApiException('This number is already registered. Please log in.');

      await submit('0981174823', 'secret1');

      expect(bloc.state.status, NetworkStatus.failure);
      expect(bloc.state.errorMessage,
          'This number is already registered. Please log in.');
      expect(bloc.state.verificationPhone, isNull);
    });

    test('a refused/failed code delivery is reported', () async {
      repo.onRegisterPhone = (_, __) async => throw const ApiException(
          'We could not send the code right now. Please try again in a moment.');

      await submit('0981174823', 'secret1');

      expect(bloc.state.errorMessage,
          'We could not send the code right now. Please try again in a moment.');
    });
  });

  group('email (outside Syria)', () {
    test('creates the account and logs in at once, with no code step',
        () async {
      await submit('  jane@example.com ', 'secret1');

      expect(repo.registerEmailCalls.single.email, 'jane@example.com');
      expect(repo.registerPhoneCalls, isEmpty);
      expect(bloc.state.status, NetworkStatus.success);
      expect(bloc.state.verificationPhone, isNull,
          reason: 'null on success = an email account, already logged in');
      expect(await secureStorage.getToken(), 'token-email');
      expect(await secureStorage.getLoggedIn(), isTrue);
    });

    test('an email that is taken shows the server message', () async {
      repo.onRegisterEmail = (_, __) async =>
          throw const ApiException('Validation failed', statusCode: 422);

      await submit('jane@example.com', 'secret1');

      expect(bloc.state.status, NetworkStatus.failure);
      expect(await secureStorage.getToken(), isNull);
    });
  });

  test('retrying after a failure clears the old error', () async {
    repo.onRegisterPhone = (_, __) async => throw Exception('offline');
    await submit('0981174823', 'secret1');
    expect(bloc.state.errorMessage, 'offline');

    repo.onRegisterPhone = FakeAuthRepository().onRegisterPhone;
    await submit('0981174823', 'secret1');

    expect(bloc.state.status, NetworkStatus.success);
    expect(bloc.state.errorMessage, isNull);
  });
}
