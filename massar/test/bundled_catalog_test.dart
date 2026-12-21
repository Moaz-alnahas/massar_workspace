import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:massar/app/core/catalog/bundled_catalog.dart';
import 'package:massar/app/core/catalog/catalog_dio_service.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/network/dio_service.dart';
import 'package:massar/app/core/secure_storage/secure_storage.dart';
import 'package:massar/app/screens/city/core/cities_service.dart';
import 'package:massar/app/screens/city_places/core/city_places_service.dart';
import 'package:massar/app/screens/favorites/core/favorites_service.dart';
import 'package:massar/app/screens/home/core/home_page_service.dart';
import 'package:massar/app/screens/place_details/core/place_details_service.dart';
import 'package:massar/app/screens/place_rating/core/place_rating_service.dart';
import 'package:massar/app/screens/search/core/search_model.dart';
import 'package:massar/app/screens/search/core/search_service.dart';

import 'helpers/fake_http_adapter.dart';

/// The real data file, read through the app's real services.
void main() {
  final source = File(BundledCatalog.asset).readAsStringSync();
  late CatalogDioService api;
  late FakeHttpAdapter server;

  void signIn(int id) {
    FlutterSecureStorage.setMockInitialValues({
      'token': 't',
      'cached_user': jsonEncode({'id': id, 'name': 'QA'}),
    });
    SecureStorage().clearCache();
  }

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    server = FakeHttpAdapter('{"status":true,"data":{}}');
    api = CatalogDioService(
      Dio(BaseOptions(baseUrl: 'https://x.test'))..httpClientAdapter = server,
      load: () async => source,
    );
  });

  test('every governorate opens with its places, all in known categories',
      () async {
    final provinces = await OfferService(api).fetchProvinces();
    expect(provinces, hasLength(14));
    expect(provinces.first.name, 'دمشق');

    var total = 0;
    for (final province in provinces) {
      final city = (await CitiesService(api).fetchProvinceById(province.id))!;
      expect(city.places, isNotEmpty, reason: province.name);
      for (final place in city.places) {
        expect(PlaceCategory.all, contains(place.category));
        expect(place.hasLocation, isTrue, reason: place.name);
        expect(place.openingTime ?? place.hoursLabel, isNotNull);
        expect(place.provinceName, province.name);
      }
      total += city.places.length;
    }
    expect(total, 46);
    expect(server.requests, isEmpty, reason: 'nothing asks the server');
  });

  test('a city filters by category and searches loose Arabic spelling',
      () async {
    final service = CityPlacesService(api);
    final all = await service.fetchPage(1);
    expect(all.total, 7);
    expect(all.counts[PlaceCategory.restaurantsCafes], 2);

    final souqs =
        await service.fetchPage(1, category: PlaceCategory.heritageSouqs);
    expect(souqs.places.single.nameEn, 'Al-Hamidiyah Souq');

    // ه for ة and ا for أ, as people type.
    final found = await service.fetchPage(1, query: 'الاموي');
    expect(found.places.map((p) => p.nameEn), contains('Umayyad Mosque'));
    expect((await service.fetchPage(1, query: 'zzz')).places, isEmpty);
  });

  test('search pages through everything, best rated first', () async {
    final service = SearchService(api);
    final seen = <int>{};
    var page = 1;
    SearchResult result;
    do {
      result = await service.search(const SearchFilters(), page: page++);
      seen.addAll(result.places.map((p) => p.id));
    } while (result.pagination.hasMore);
    expect(seen, hasLength(46));

    final first = await service.search(const SearchFilters());
    expect(first.places.first.rating, 5);
  });

  test('top rated restaurants are restaurants only', () async {
    final top = await OfferService(api).fetchTopRated('restaurant');
    expect(top, hasLength(10));
    expect(top.every((p) => p.isRestaurant), isTrue);
    expect(top.first.rating, greaterThanOrEqualTo(top.last.rating));
  });

  test('offers link to their restaurant and stop after their last day', () {
    final catalog = BundledCatalog.parse(source);
    final offers = catalog.offers(today: DateTime(2027, 3, 31, 20));
    expect(offers, hasLength(2));
    final offer = OfferData.fromJson(offers.first);
    expect(offer.place!.name, contains('الليوان'));
    expect(offer.targetPlaceId, offer.place!.id);
    expect(catalog.offers(today: DateTime(2027, 4, 1)), isEmpty);
  });

  test('in English nothing is left in Arabic', () {
    final catalog = BundledCatalog.parse(source);
    final arabicLetter = RegExp('[\u0600-\u06FF]');
    const s = AppStrings('en');

    void check(String owner, Iterable<String?> texts) {
      for (final text in texts) {
        expect(text, isNotEmpty, reason: owner);
        expect(text, isNot(contains(arabicLetter)), reason: owner);
      }
    }

    for (final place in catalog.places.map(Place.fromJson)) {
      check(place.name, [
        place.nameFor(arabic: false),
        place.eraFor(arabic: false),
        place.addressFor(arabic: false),
        place.summaryFor(arabic: false),
        place.descriptionFor(arabic: false),
        place.bestTimeFor(arabic: false),
        place.provinceNameFor(arabic: false),
        s.placeTag(place),
        s.dataLabel(place.priceLabel!),
        if (place.hoursLabel != null) s.dataLabel(place.hoursLabel!),
        ...place.highlightsFor(arabic: false),
      ]);
      expect(place.highlightsEn, hasLength(place.highlights.length));
      expect(place.eraFor(arabic: true), place.era);
    }
    for (final province in catalog.provinces.map(ProvinceData.fromJson)) {
      check(province.name, [
        province.nameFor(arabic: false),
        province.descriptionFor(arabic: false),
      ]);
    }
    for (final json in catalog.offers(today: DateTime(2027))) {
      final offer = OfferData.fromJson(json);
      check(offer.title, [
        offer.titleFor(arabic: false),
        offer.descriptionFor(arabic: false),
      ]);
    }
  });

  test('an unknown place is "not found"', () async {
    await expectLater(
      PlaceDetailsService(api).fetchPlace(999),
      throwsA(isA<ApiException>()
          .having((e) => e.statusCode, 'statusCode', 404)),
    );
  });

  test('favorites are kept per account; guests have none', () async {
    final favorites = FavoritesService(api);
    await expectLater(
        favorites.addFavorite(1), throwsA(isA<ApiException>()));

    signIn(1);
    await Future.wait([favorites.addFavorite(1), favorites.addFavorite(2)]);
    expect((await favorites.fetchFavorites()).map((p) => p.id), {1, 2});
    expect((await PlaceDetailsService(api).fetchPlace(1))!.isFavorite, isTrue);
    await favorites.removeFavorite(1);
    expect((await favorites.fetchFavorites()).single.id, 2);

    signIn(2);
    expect(await favorites.fetchFavorites(), isEmpty);
  });

  test('a rating joins the average, and removing it restores it', () async {
    signIn(1);
    final rating = PlaceRatingService(api);
    final before = (await PlaceDetailsService(api).fetchPlace(7))!;
    final saved = await rating.save(7, 1, 'meh');
    expect(saved.count, before.ratingsCount + 1);
    expect(saved.average, lessThan(before.rating));
    expect(saved.myRating, 1);
    final removed = await rating.remove(7);
    expect(removed.average, before.rating);
    expect(removed.myRating, isNull);
  });

  test('accounts still go to the server', () async {
    await api.post('/api/auth/login', {});
    expect(server.requests.single.path, '/api/auth/login');
  });
}
