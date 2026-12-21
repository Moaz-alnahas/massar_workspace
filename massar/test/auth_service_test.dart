import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:massar/app/core/auth/auth_service.dart';
import 'package:massar/app/core/media/photo_picker.dart';
import 'package:massar/app/core/network/dio_service.dart';

import 'helpers/fake_http_adapter.dart';

// Bodies copied from what the Laravel API really returned (see the live run
// recorded in docs/CHANGELOG.md).
const _sessionJson = '''
{"status":true,"message":"Phone number verified","data":{
  "user":{"id":9,"name":"user_963981174823","email":null,"phone":"963981174823",
          "provider":null,"profile_image":null,
          "created_at":"2026-10-31T16:30:00.000000Z","updated_at":"2026-10-31T16:30:00.000000Z"},
  "token":"1|abcdefghijklmnopqrstuvwxyz","token_type":"Bearer"}}
''';

// An email sign-up made before Google sign-in replaced it, still unconfirmed.
const _emailChallengeJson = '''
{"status":true,"message":"Verification code sent","data":{"email":"jane@example.com","expires_in":300}}
''';

const _challengeJson = '''
{"status":true,"message":"Verification code sent","data":{"phone":"963981174823","expires_in":60}}
''';

AuthService _service(FakeHttpAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'http://test.local'))
    ..httpClientAdapter = adapter;
  return AuthService(DioService(dio));
}

void main() {
  group('isEmailIdentifier', () {
    test('an "@" means email, everything else is a phone number', () {
      expect(isEmailIdentifier('jane@example.com'), isTrue);
      expect(isEmailIdentifier('0981174823'), isFalse);
      expect(isEmailIdentifier('+963 981 174 823'), isFalse);
    });
  });

  group('login', () {
    test('an email goes to the email endpoint with {email, password}',
        () async {
      final adapter = FakeHttpAdapter(_sessionJson);
      await _service(adapter).login('  jane@example.com ', 'secret1');

      final request = adapter.requests.single;
      expect(request.uri.path, '/api/auth/login');
      expect(request.data, {'email': 'jane@example.com', 'password': 'secret1'});
    });

    test('a phone number goes to the phone endpoint with {phone, password}',
        () async {
      final adapter = FakeHttpAdapter(_sessionJson);
      await _service(adapter).login('0981174823', 'secret1');

      final request = adapter.requests.single;
      expect(request.uri.path, '/api/auth/phone/login');
      expect(request.data, {'phone': '0981174823', 'password': 'secret1'});
    });

    test('parses the token and the user (phone-only users have no email)',
        () async {
      final (token, user) =
          await _service(FakeHttpAdapter(_sessionJson)).login('0981174823', 'x');

      expect(token, '1|abcdefghijklmnopqrstuvwxyz');
      expect(user.id, 9);
      expect(user.phone, '963981174823');
      expect(user.email, isNull);
    });

    test('"number not confirmed" (403) keeps its status and payload',
        () async {
      final adapter = FakeHttpAdapter(
        '{"status":false,"message":"Please confirm your phone number first.",'
        '"data":{"requires_verification":true,"phone":"963981174823"}}',
        status: 403,
      );

      await expectLater(
        _service(adapter).login('0981174823', 'secret1'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 403)
              .having((e) => e.message, 'message',
                  'Please confirm your phone number first.')
              .having((e) => e.payload?['requires_verification'], 'flag', true)
              .having((e) => e.payload?['phone'], 'phone', '963981174823'),
        ),
      );
    });

    test('"no account with this number" (404) message reaches the caller',
        () async {
      final adapter = FakeHttpAdapter(
        '{"status":false,"message":"No account found with this number","data":null}',
        status: 404,
      );

      await expectLater(
        _service(adapter).login('0981174823', 'secret1'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 404)
              .having((e) => e.toString(), 'toString',
                  'Exception: No account found with this number'),
        ),
      );
    });

    test('an ApiException still looks like the old plain Exception', () {
      expect(const ApiException('Invalid credentials'), isA<Exception>());
      expect(const ApiException('Invalid credentials').toString(),
          'Exception: Invalid credentials');
    });
  });

  group('sign up', () {
    test('Google: the ID token is sent and a new account is reported',
        () async {
      final adapter = FakeHttpAdapter(
        '{"status":true,"message":"Google login successful","data":{'
        '"user":{"id":12,"name":"Jane Doe","email":"jane@gmail.com","phone":null,'
        '"provider":"google","profile_image":"https://lh3.googleusercontent.com/a/x"},'
        '"token":"5|abc","token_type":"Bearer","is_new":true}}',
        status: 201,
      );
      final (token, user, isNew) =
          await _service(adapter).loginWithGoogle('google-id-token');

      expect(adapter.requests.single.uri.path, '/api/auth/google');
      expect(adapter.requests.single.data, {'id_token': 'google-id-token'});
      expect(token, '5|abc');
      expect(user.email, 'jane@gmail.com');
      expect(isNew, isTrue);
    });

    test('phone: returns the number a code was sent to and its lifetime',
        () async {
      final adapter = FakeHttpAdapter(_challengeJson, status: 201);
      final challenge =
          await _service(adapter).registerWithPhone('0981174823', 'secret1');

      expect(adapter.requests.single.uri.path, '/api/auth/phone/register');
      expect(adapter.requests.single.data,
          {'phone': '0981174823', 'password': 'secret1'});
      expect(challenge.phone, '963981174823');
      expect(challenge.expiresIn, 60);
    });
  });

  group('code', () {
    test('verify sends {phone, code} and returns the session', () async {
      final adapter = FakeHttpAdapter(_sessionJson);
      final (token, user) =
          await _service(adapter).verifyOtp('963981174823', '482913');

      expect(adapter.requests.single.uri.path, '/api/auth/phone/verify');
      expect(adapter.requests.single.data,
          {'phone': '963981174823', 'code': '482913'});
      expect(token, isNotEmpty);
      expect(user.phone, '963981174823');
    });

    test('a wrong code surfaces the server message', () async {
      final adapter = FakeHttpAdapter(
        '{"status":false,"message":"The code is incorrect.","data":{"reason":"invalid"}}',
        status: 422,
      );

      await expectLater(
        _service(adapter).verifyOtp('963981174823', '000000'),
        throwsA(isA<ApiException>()
            .having((e) => e.message, 'message', 'The code is incorrect.')),
      );
    });

    test('an email is verified at the email endpoint', () async {
      final adapter = FakeHttpAdapter(_sessionJson);
      await _service(adapter).verifyOtp('jane@example.com', '482913');

      expect(adapter.requests.single.uri.path, '/api/auth/email/verify');
      expect(adapter.requests.single.data,
          {'email': 'jane@example.com', 'code': '482913'});
    });

    test('resend for an email asks the email endpoint', () async {
      final adapter = FakeHttpAdapter(_emailChallengeJson);
      final challenge = await _service(adapter).resendOtp('jane@example.com');

      expect(adapter.requests.single.uri.path, '/api/auth/email/resend');
      expect(adapter.requests.single.data, {'email': 'jane@example.com'});
      expect(challenge.phone, 'jane@example.com');
    });

    test('resend asks for a new code for the number', () async {
      final adapter = FakeHttpAdapter(_challengeJson);
      final challenge = await _service(adapter).resendOtp('963981174823');

      expect(adapter.requests.single.uri.path, '/api/auth/phone/resend');
      expect(adapter.requests.single.data, {'phone': '963981174823'});
      expect(challenge.expiresIn, 60);
    });
  });

  group('profile', () {
    // Bodies as the Laravel API returns them (checked live against the
    // backend on 2026-10-31).
    const profileJson = '''
{"status":true,"message":"Profile updated successfully","data":{"id":8,"name":"Moaz QA",
 "email":"settings.qa@example.com","phone":null,"provider":null,"profile_image":null,
 "created_at":"2026-10-31T15:10:42.000000Z","updated_at":"2026-10-31T15:19:57.000000Z"}}
''';

    test('updateName: PUT /api/auth/profile with the trimmed name, signed in',
        () async {
      final adapter = FakeHttpAdapter(profileJson);
      final user = await _service(adapter).updateName('  Moaz QA ');

      final request = adapter.requests.single;
      expect(request.method, 'PUT');
      expect(request.uri.path, '/api/auth/profile');
      expect(request.data, {'name': 'Moaz QA'});
      expect(request.extra['requiresAuth'], isTrue);
      expect(user.name, 'Moaz QA');
      expect(user.email, 'settings.qa@example.com');
    });

    test(
        'updateNameAndPhoto: multipart POST with _method=PUT (PHP only reads '
        'multipart on POST), the trimmed name and the image, signed in',
        () async {
      final adapter = FakeHttpAdapter(
        '{"status":true,"message":"Profile updated successfully","data":{"id":8,'
        '"name":"Moaz QA","email":null,"phone":"963981174823","provider":null,'
        '"profile_image":"/storage/profiles/abc.jpg"}}',
      );
      final user = await _service(adapter).updateNameAndPhoto(
        '  Moaz QA ',
        PickedPhoto(bytes: Uint8List.fromList([9, 8, 7, 6]), filename: 'me.png'),
      );

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.uri.path, '/api/auth/profile');
      expect(request.extra['requiresAuth'], isTrue);

      final form = request.data as FormData;
      expect(
        {for (final f in form.fields) f.key: f.value},
        {'_method': 'PUT', 'name': 'Moaz QA'},
      );
      final image = form.files.single;
      expect(image.key, 'image');
      expect(image.value.filename, 'me.png');
      expect(image.value.length, 4);

      expect(user.name, 'Moaz QA');
      expect(user.profileImage, '/storage/profiles/abc.jpg');
    });

    test('updateNameAndPhoto: a photo that is too big carries the field error',
        () async {
      final adapter = FakeHttpAdapter(
        '{"status":false,"message":"Validation failed","data":{"image":["The image field must not be greater than 2048 kilobytes."]}}',
        status: 422,
      );

      await expectLater(
        _service(adapter).updateNameAndPhoto(
          'Moaz',
          PickedPhoto(bytes: Uint8List(8), filename: 'big.jpg'),
        ),
        throwsA(isA<ApiException>().having((e) => e.displayMessage,
            'displayMessage',
            'The image field must not be greater than 2048 kilobytes.')),
      );
    });

    test('updateName: a taken name carries the field error', () async {
      final adapter = FakeHttpAdapter(
        '{"status":false,"message":"Validation failed","data":{"name":["The name has already been taken."]}}',
        status: 422,
      );

      await expectLater(
        _service(adapter).updateName('Taken'),
        throwsA(isA<ApiException>()
            .having((e) => e.statusCode, 'statusCode', 422)
            .having((e) => e.displayMessage, 'displayMessage',
                'The name has already been taken.')),
      );
    });

    test('changePassword: POST with old_password / new_password / confirmation, signed in',
        () async {
      final adapter = FakeHttpAdapter(
          '{"status":true,"message":"Password changed successfully","data":null}');

      await _service(adapter).changePassword(
        oldPassword: 'old-pass',
        newPassword: 'new-pass-1',
        confirmation: 'new-pass-1',
      );

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.uri.path, '/api/auth/change-password');
      expect(request.data, {
        'old_password': 'old-pass',
        'new_password': 'new-pass-1',
        'new_password_confirmation': 'new-pass-1',
      });
      expect(request.extra['requiresAuth'], isTrue);
    });

    test('changePassword: a wrong current password is a 400 with the message',
        () async {
      final adapter = FakeHttpAdapter(
        '{"status":false,"message":"Current password is incorrect","data":null}',
        status: 400,
      );

      await expectLater(
        _service(adapter).changePassword(
          oldPassword: 'wrong',
          newPassword: 'new-pass-1',
          confirmation: 'new-pass-1',
        ),
        throwsA(isA<ApiException>()
            .having((e) => e.displayMessage, 'displayMessage',
                'Current password is incorrect')),
      );
    });
  });
}
