import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:massar/app/core/network/dio_service.dart';
import 'package:massar/app/screens/search/core/search_service.dart';
import 'package:massar/app/screens/search/core/search_model.dart';

import 'helpers/fake_http_adapter.dart';

SearchService _serviceWith(FakeHttpAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'http://test.local'))
    ..httpClientAdapter = adapter;
  return SearchService(DioService(dio));
}

void main() {
  // A real response captured from GET /api/search on the Laravel backend.
  final realResponse =
      File('test/fixtures/search_success.json').readAsStringSync();

  group('SearchService.search', () {
    test('parses a real backend response into places + pagination', () async {
      final adapter = FakeHttpAdapter(realResponse);
      final result = await _serviceWith(adapter).search(const SearchFilters());

      expect(result.places, hasLength(3));
      expect(result.places.first.name, 'story of mountain');
      expect(result.places.first.type, 'restaurant');
      expect(result.places.first.minPrice, '20000.00');
      expect(result.pagination.total, 3);
      expect(result.pagination.currentPage, 1);
      expect(result.pagination.hasMore, isFalse);
    });

    test('sends only the filters the user chose, URL-encoded', () async {
      final adapter = FakeHttpAdapter(realResponse);
      await _serviceWith(adapter).search(
        const SearchFilters(
          query: 'مطعم الشام',
          category: 'restaurants_cafes',
          provinceId: 3,
          sortBy: 'name',
          sortOrder: 'asc',
        ),
        page: 2,
      );

      final request = adapter.requests.single;
      expect(request.uri.path, '/api/search');
      expect(request.uri.queryParameters, {
        'query': 'مطعم الشام',
        'category': 'restaurants_cafes',
        'province_id': '3',
        'sort_by': 'name',
        'sort_order': 'asc',
        'page': '2',
      });
    });

    test('omits empty query and "all" filters', () async {
      final adapter = FakeHttpAdapter(realResponse);
      await _serviceWith(adapter).search(const SearchFilters(query: '   '));

      expect(adapter.requests.single.uri.queryParameters.keys,
          unorderedEquals(['sort_by', 'sort_order', 'page']));
    });

    test('a validation error (422) is thrown, not swallowed', () async {
      final adapter = FakeHttpAdapter(
        '{"status":false,"message":"Validation failed","data":{"type":["The selected type is invalid."]}}',
        status: 422,
      );

      await expectLater(
        _serviceWith(adapter).search(const SearchFilters(category: 'spaceship')),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('Validation failed'),
          ),
        ),
      );
    });

    test('an empty body yields an empty result instead of crashing', () async {
      final adapter = FakeHttpAdapter('{"status":true,"message":"Success"}');
      final result = await _serviceWith(adapter).search(const SearchFilters());

      expect(result.places, isEmpty);
      expect(result.pagination.total, 0);
    });
  });

  group('SearchService.fetchProvinces', () {
    test('parses the cities list', () async {
      final adapter = FakeHttpAdapter('''
{"status":true,"message":"Success","data":[
 {"id":3,"name":"Damascus","image":"/storage/provinces/a.jpg","description":"d",
  "created_at":"2026-03-25T04:00:01.000000Z","updated_at":"2026-03-25T04:00:01.000000Z"}]}
''');

      final provinces = await _serviceWith(adapter).fetchProvinces();

      expect(provinces.single.id, 3);
      expect(provinces.single.name, 'Damascus');
      expect(adapter.requests.single.uri.path, '/api/provinces');
    });
  });
}
