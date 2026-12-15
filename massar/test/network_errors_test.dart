import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/network/dio_service.dart';
import 'package:massar/app/core/utils/app_logger.dart';

import 'helpers/fake_http_adapter.dart';

DioException _noResponse(DioExceptionType type) => DioException(
      requestOptions: RequestOptions(path: '/api/x'),
      type: type,
      // The raw technical text that used to reach the screen.
      message: 'The request connection took longer than 0:00:30.000000 and it was aborted.',
    );

DioException _withResponse(int status, dynamic body) => DioException(
      requestOptions: RequestOptions(path: '/api/x'),
      type: DioExceptionType.badResponse,
      response: Response(
        requestOptions: RequestOptions(path: '/api/x'),
        statusCode: status,
        data: body,
      ),
    );

void main() {
  final service = DioService(Dio());

  group('what the user reads when there is no answer', () {
    test('timeouts: a plain sentence, not "took longer than 0:00:30.000000"', () {
      for (final type in [
        DioExceptionType.connectionTimeout,
        DioExceptionType.sendTimeout,
        DioExceptionType.receiveTimeout,
      ]) {
        expect(service.haveErrorLogic(_noResponse(type)), NetworkMessages.timeout);
      }
    });

    test('no internet / server down / bad certificate / unknown', () {
      for (final type in [
        DioExceptionType.connectionError,
        DioExceptionType.badCertificate,
        DioExceptionType.unknown,
      ]) {
        expect(service.haveErrorLogic(_noResponse(type)), NetworkMessages.noConnection);
      }
    });

    test('no message ever contains Dio\'s technical wording', () {
      for (final type in DioExceptionType.values) {
        final text = service.haveErrorLogic(_noResponse(type));
        expect(text, isNot(contains('RequestOptions')));
        expect(text, isNot(contains('0:00:30')));
        expect(text, isNot(contains('DioException')));
      }
    });
  });

  group('what the user reads when the server answers', () {
    test('the API\'s own message is passed on', () {
      expect(
        service.haveErrorLogic(_withResponse(422, {
          'status': false,
          'message': 'The code is incorrect.',
          'data': null,
        })),
        'The code is incorrect.',
      );
    });

    test('even a 503 keeps the API\'s own message ("could not send the code")', () {
      expect(
        service.haveErrorLogic(_withResponse(503, {
          'status': false,
          'message': 'We could not send the code right now. Please try again in a moment.',
          'data': null,
        })),
        'We could not send the code right now. Please try again in a moment.',
      );
    });

    test('a crashed server (500, HTML or Laravel\'s bare message) is a friendly sentence', () {
      expect(service.haveErrorLogic(_withResponse(500, '<html>Server Error</html>')),
          NetworkMessages.serverProblem);
      expect(service.haveErrorLogic(_withResponse(500, {'message': 'SQLSTATE[HY000]: General error'})),
          NetworkMessages.serverProblem);
      expect(service.haveErrorLogic(_withResponse(502, null)), NetworkMessages.serverProblem);
    });

    test('Laravel\'s short client-error answers are kept', () {
      expect(service.haveErrorLogic(_withResponse(401, {'message': 'Unauthenticated.'})),
          'Unauthenticated.');
      expect(service.haveErrorLogic(_withResponse(429, {'message': 'Too Many Attempts.'})),
          'Too Many Attempts.');
    });

    test('an unreadable answer is the generic sentence', () {
      expect(service.haveErrorLogic(_withResponse(404, '<html>')), NetworkMessages.generic);
      expect(service.haveErrorLogic(_withResponse(400, null)), NetworkMessages.generic);
    });
  });

  group('through a real request', () {
    test('a 500 page becomes ApiException with the friendly text and the status', () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://test.local'))
        ..httpClientAdapter = FakeHttpAdapter('{"message":"Server Error"}', status: 500);

      await expectLater(
        DioService(dio).get('/api/offers'),
        throwsA(isA<ApiException>()
            .having((e) => e.message, 'message', NetworkMessages.serverProblem)
            .having((e) => e.statusCode, 'statusCode', 500)),
      );
    });
  });

  group('every one of these messages is translated', () {
    const ar = AppStrings('ar');

    for (final message in [
      NetworkMessages.noConnection,
      NetworkMessages.timeout,
      NetworkMessages.serverProblem,
      NetworkMessages.generic,
    ]) {
      test(message, () {
        final translated = ar.message(message);
        expect(translated, isNot(message));
        expect(RegExp(r'[؀-ۿ]').hasMatch(translated), isTrue);
      });
    }
  });

  group('redact (what may be printed while developing)', () {
    test('passwords, codes and tokens are hidden', () {
      final safe = redact({
        'identifier': '0981174823',
        'password': 'secret123',
        'code': '482913',
        'data': {
          'token': '1|abcdef',
          'user': {'name': 'Jane'},
          'new_password': 'x',
        },
      }) as Map;

      expect(safe['identifier'], '0981174823');
      expect(safe['password'], '***');
      expect(safe['code'], '***');
      expect((safe['data'] as Map)['token'], '***');
      expect((safe['data'] as Map)['new_password'], '***');
      expect(((safe['data'] as Map)['user'] as Map)['name'], 'Jane');
      expect(safe.toString(), isNot(contains('secret123')));
      expect(safe.toString(), isNot(contains('482913')));
      expect(safe.toString(), isNot(contains('abcdef')));
    });

    test('the match is case-insensitive and reaches into lists', () {
      final safe = redact([
        {'Password': 'p1'},
        {'Authorization': 'Bearer abc'},
      ]) as List;

      expect(safe.toString(), isNot(contains('p1')));
      expect(safe.toString(), isNot(contains('Bearer abc')));
    });

    test('a photo upload prints only its field names and file count', () {
      final form = FormData.fromMap({
        '_method': 'PUT',
        'name': 'Jane',
        'image': MultipartFile.fromBytes([1, 2, 3], filename: 'me.png'),
      });

      final text = redact(form).toString();

      expect(text, contains('files: 1'));
      expect(text, contains('name'));
      expect(text, isNot(contains('me.png')));
    });

    test('plain values pass through', () {
      expect(redact(null), isNull);
      expect(redact('hello'), 'hello');
      expect(redact(5), 5);
    });
  });
}
