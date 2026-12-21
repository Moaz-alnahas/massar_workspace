import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:massar/app/core/network/dio_service.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/core/secure_storage/secure_storage.dart';
import 'package:massar/app/screens/login/bloc/login_bloc.dart';
import 'package:massar/app/screens/login/bloc/login_event.dart';
import 'package:massar/app/screens/login/bloc/login_state.dart';

import 'helpers/app_test_helpers.dart';

void main() {
  late FakeAuthRepository repo;
  late LoginBloc bloc;
  late List<LoginState> states;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    repo = FakeAuthRepository();
    bloc = LoginBloc(authRepository: repo);
    states = [];
    bloc.stream.listen(states.add);
  });

  tearDown(() => bloc.close());

  Future<void> submit(String identifier, String password) async {
    bloc.add(LoginSubmittedEvent(identifier: identifier, password: password));
    await bloc.stream.firstWhere((s) => !s.status.isInProgress);
  }

  test('starts idle with no error', () {
    expect(bloc.state.status, NetworkStatus.initial);
    expect(bloc.state.errorMessage, isNull);
    expect(bloc.state.needsVerification, isFalse);
  });

  test('empty fields fail locally without calling the API', () async {
    await submit('  ', '');

    expect(bloc.state.status, NetworkStatus.failure);
    expect(bloc.state.errorMessage,
        'Please enter your phone number or email, and password');
    expect(repo.loginCalls, isEmpty);
  });

  test('success: inProgress -> success, and the session is saved', () async {
    await submit('  qa@example.com  ', 'secret');

    expect(states.map((s) => s.status),
        [NetworkStatus.inProgress, NetworkStatus.success]);
    expect(repo.loginCalls.single.identifier, 'qa@example.com',
        reason: 'the identifier is trimmed');
    expect(await secureStorage.getToken(), 'token-123');
    expect(await secureStorage.getLoggedIn(), isTrue);
    expect(await secureStorage.getUser(), contains('qa@example.com'));
  });

  test('a phone number is passed through as the identifier', () async {
    await submit('0981174823', 'secret');

    expect(repo.loginCalls.single.identifier, '0981174823');
    expect(bloc.state.status, NetworkStatus.success);
  });

  test('failure: the server message is shown without the "Exception:" prefix',
      () async {
    repo.onLogin = (_, __) async => throw Exception('Invalid credentials');

    await submit('qa@example.com', 'wrong');

    expect(bloc.state.status, NetworkStatus.failure);
    expect(bloc.state.errorMessage, 'Invalid credentials');
    expect(bloc.state.needsVerification, isFalse);
    expect(await secureStorage.getToken(), isNull,
        reason: 'a failed login must not store anything');
    expect(await secureStorage.getLoggedIn(), isFalse);
  });

  test('a number with no account says so', () async {
    repo.onLogin = (_, __) async => throw const ApiException(
          'No account found with this number',
          statusCode: 404,
        );

    await submit('0981174823', 'secret');

    expect(bloc.state.status, NetworkStatus.failure);
    expect(bloc.state.errorMessage, 'No account found with this number');
    expect(bloc.state.needsVerification, isFalse);
  });

  test('right password but unconfirmed number -> needsVerification + the phone',
      () async {
    repo.onLogin = (_, __) async => throw const ApiException(
          'Please confirm your phone number first.',
          statusCode: 403,
          data: {
            'status': false,
            'message': 'Please confirm your phone number first.',
            'data': {'requires_verification': true, 'phone': '963981174823'},
          },
        );

    await submit('0981174823', 'secret');

    expect(bloc.state.status, NetworkStatus.failure);
    expect(bloc.state.needsVerification, isTrue);
    expect(bloc.state.phone, '963981174823');
    expect(await secureStorage.getToken(), isNull);
  });

  test('right password but unconfirmed email -> needsVerification + the email',
      () async {
    repo.onLogin = (_, __) async => throw const ApiException(
          'Please confirm your email first.',
          statusCode: 403,
          data: {
            'status': false,
            'message': 'Please confirm your email first.',
            'data': {'requires_verification': true, 'email': 'jane@example.com'},
          },
        );

    await submit('jane@example.com', 'secret');

    expect(bloc.state.needsVerification, isTrue);
    expect(bloc.state.phone, 'jane@example.com');
    expect(await secureStorage.getToken(), isNull);
  });

  test('a 403 that is not about verification is just an error', () async {
    repo.onLogin = (_, __) async => throw const ApiException(
          'Forbidden',
          statusCode: 403,
          data: {'status': false, 'message': 'Forbidden', 'data': null},
        );

    await submit('qa@example.com', 'secret');

    expect(bloc.state.needsVerification, isFalse);
    expect(bloc.state.errorMessage, 'Forbidden');
  });

  test('retrying after a failure clears the old error and the verification flag',
      () async {
    repo.onLogin = (_, __) async => throw const ApiException(
          'Please confirm your phone number first.',
          statusCode: 403,
          data: {
            'data': {'requires_verification': true, 'phone': '963981174823'},
          },
        );
    await submit('0981174823', 'secret');
    expect(bloc.state.needsVerification, isTrue);

    repo.onLogin = FakeAuthRepository().onLogin;
    states.clear();
    await submit('0981174823', 'secret');

    expect(states.first.status, NetworkStatus.inProgress);
    expect(states.first.errorMessage, isNull, reason: 'cleared on retry');
    expect(states.first.needsVerification, isFalse);
    expect(bloc.state.status, NetworkStatus.success);
  });
}
