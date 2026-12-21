import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:massar/app/core/catalog/bundled_catalog.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/network/dio_service.dart';
import 'package:massar/app/core/secure_storage/secure_storage.dart';

/// Answers the requests about cities, places and offers from the data file
/// shipped with the app ([BundledCatalog]) instead of the server; accounts
/// and everything else still go to the server.
///
/// The signed-in user's favorites and ratings of these places are kept on
/// the phone, per account. Turned on by `AppConfig.useBundledCatalog`.
class CatalogDioService extends DioService {
  final Future<String> Function() _load;
  final SecureStorage _storage;

  CatalogDioService(
    super.dio, {
    Future<String> Function()? load,
    SecureStorage? storage,
  })  : _load = load ?? (() => rootBundle.loadString(BundledCatalog.asset)),
        _storage = storage ?? SecureStorage();

  Future<BundledCatalog>? _loading;
  Future<BundledCatalog> get _catalog async {
    try {
      return await (_loading ??= _load().then(BundledCatalog.parse));
    } catch (_) {
      _loading = null; // "Try again" reads the file again
      rethrow;
    }
  }

  static final _province = RegExp(r'^/api/provinces/(\d+)$');
  static final _provincePlaces = RegExp(r'^/api/provinces/(\d+)/places$');
  static final _place = RegExp(r'^/api/places/(\d+)$');
  static final _rating = RegExp(r'^/api/places/(\d+)/rating$');
  static final _favorite = RegExp(r'^/api/favorites/(\d+)$');

  static int? _id(RegExp pattern, String path) {
    final match = pattern.firstMatch(path);
    return match == null ? null : int.parse(match.group(1)!);
  }

  static Map<String, dynamic> _ok(Object? data) =>
      {'status': true, 'data': data};

  static const _notFound = ApiException('Place not found', statusCode: 404);

  @override
  Future<dynamic> get(String endpoint, {bool requiresAuth = false}) async {
    final uri = Uri.parse(endpoint);
    final query = uri.queryParameters;

    switch (uri.path) {
      case '/api/provinces':
        return _ok((await _catalog).provinces);
      case '/api/offers':
        return _ok((await _catalog).offers());
      case '/api/places/top-rated':
        final places = (await _places()).where((p) =>
            query['type'] == null || p['type'] == query['type']);
        final limit = int.tryParse(query['limit'] ?? '') ?? 10;
        return _ok(_sorted(places, 'rating', 'desc').take(limit).toList());
      case '/api/search':
        final places = _filter(await _places(), query, query['query']);
        final (items, page) = _page(
          _sorted(places, query['sort_by'], query['sort_order']),
          query,
          15,
        );
        return _ok({'data': items, 'pagination': page});
      case '/api/favorites':
        final saved = (await _userData()).favorites;
        final catalog = await _catalog;
        final bySlug = {
          for (final p in await _places()) catalog.slugOf(p['id'] as int): p,
        };
        final items = [
          for (final slug in saved)
            if (bySlug[slug] != null) bySlug[slug],
        ];
        return _ok({
          'data': items,
          'pagination': {'current_page': 1, 'last_page': 1},
        });
    }

    final provinceId =
        _id(_province, uri.path) ?? _id(_provincePlaces, uri.path);
    if (provinceId != null) {
      final catalog = await _catalog;
      final inCity = _sorted(
        (await _places()).where((p) => p['province_id'] == provinceId),
        null,
        null,
      );
      if (_provincePlaces.hasMatch(uri.path)) {
        final (items, page) =
            _page(_filter(inCity, query, query['q']).toList(), query, 20);
        return _ok({
          'places': items,
          'meta': page,
          'counts': {
            'all': inCity.length,
            for (final category in PlaceCategory.all)
              category: inCity.where((p) => p['category'] == category).length,
          },
        });
      }
      final province =
          catalog.provinces.where((p) => p['id'] == provinceId).firstOrNull;
      if (province == null) throw _notFound;
      return _ok({
        'province': province,
        'places': inCity,
        'offers': catalog
            .offers()
            .where((o) => o['province_id'] == provinceId)
            .toList(),
      });
    }

    final placeId = _id(_place, uri.path);
    if (placeId != null) {
      final place =
          (await _places()).where((p) => p['id'] == placeId).firstOrNull;
      if (place == null) throw _notFound;
      return _ok({
        ...place,
        'offers': (await _catalog)
            .offers()
            .where((o) => o['place_id'] == placeId)
            .toList(),
      });
    }

    return super.get(endpoint, requiresAuth: requiresAuth);
  }

  @override
  Future<dynamic> post(
    String endpoint,
    dynamic body, {
    bool requiresAuth = false,
  }) async {
    if (endpoint == '/api/favorites') {
      final slug = await _slug(JsonRead.toInt(body['place_id']));
      await _change((data) {
        data.favorites
          ..remove(slug)
          ..insert(0, slug);
      });
      return _ok(null);
    }
    final rated = _id(_rating, endpoint);
    if (rated != null) {
      final slug = await _slug(rated);
      await _change((data) => data.ratings[slug] = {
            'stars': body['rating'],
            'comment': body['comment'],
          });
      return _ratingSummary(rated);
    }
    return super.post(endpoint, body, requiresAuth: requiresAuth);
  }

  @override
  Future<dynamic> delete(String endpoint, {bool requiresAuth = false}) async {
    final favorite = _id(_favorite, endpoint);
    if (favorite != null) {
      final slug = await _slug(favorite);
      await _change((data) => data.favorites.remove(slug));
      return _ok(null);
    }
    final rated = _id(_rating, endpoint);
    if (rated != null) {
      final slug = await _slug(rated);
      await _change((data) => data.ratings.remove(slug));
      return _ratingSummary(rated);
    }
    return super.delete(endpoint, requiresAuth: requiresAuth);
  }

  Future<String> _slug(int placeId) async {
    final catalog = await _catalog;
    if (!catalog.hasPlace(placeId)) throw _notFound;
    return catalog.slugOf(placeId);
  }

  Future<Map<String, dynamic>> _ratingSummary(int placeId) async =>
      _ok((await _places()).firstWhere((p) => p['id'] == placeId));

  /// Every place, with this user's heart and stars on it.
  Future<List<Map<String, dynamic>>> _places() async {
    final catalog = await _catalog;
    final user = await _userData();
    return [
      for (final place in catalog.places)
        _withUser(place, catalog.slugOf(place['id'] as int), user),
    ];
  }

  static Map<String, dynamic> _withUser(
    Map<String, dynamic> place,
    String slug,
    _UserData user,
  ) {
    final rating = JsonRead.map(user.ratings[slug]);
    final stars = JsonRead.toInt(rating?['stars']);
    final average = JsonRead.toDouble(place['rating_avg']);
    final count = JsonRead.toInt(place['ratings_count']);
    return {
      ...place,
      'is_favorite': user.favorites.contains(slug),
      if (rating != null) ...{
        'rating_avg': (average * count + stars) / (count + 1),
        'ratings_count': count + 1,
        'my_rating': stars,
        'my_comment': rating['comment'],
      },
    };
  }

  static Iterable<Map<String, dynamic>> _filter(
    Iterable<Map<String, dynamic>> places,
    Map<String, String> query,
    String? text,
  ) =>
      places.where((p) =>
          (query['category'] == null || p['category'] == query['category']) &&
          (query['province_id'] == null ||
              '${p['province_id']}' == query['province_id']) &&
          BundledCatalog.matches(p, text ?? ''));

  /// By rating or name; anything else keeps the file's order.
  static List<Map<String, dynamic>> _sorted(
    Iterable<Map<String, dynamic>> places,
    String? by,
    String? order,
  ) {
    final list = places.toList();
    if (by != 'rating' && by != 'name') return list;

    int compare(Map<String, dynamic> a, Map<String, dynamic> b) {
      if (by == 'name') {
        return JsonRead.string(a['name']).compareTo(JsonRead.string(b['name']));
      }
      final rating = JsonRead.toDouble(a['rating_avg'])
          .compareTo(JsonRead.toDouble(b['rating_avg']));
      return rating != 0
          ? rating
          : JsonRead.toInt(a['ratings_count'])
              .compareTo(JsonRead.toInt(b['ratings_count']));
    }

    return list
      ..sort((a, b) => order == 'desc' ? compare(b, a) : compare(a, b));
  }

  static (List<Map<String, dynamic>>, Map<String, dynamic>) _page(
    List<Map<String, dynamic>> items,
    Map<String, String> query,
    int defaultSize,
  ) {
    final page = math.max(1, int.tryParse(query['page'] ?? '') ?? 1);
    final size =
        math.max(1, int.tryParse(query['per_page'] ?? '') ?? defaultSize);
    return (
      items.skip((page - 1) * size).take(size).toList(),
      {
        'current_page': page,
        'last_page': math.max(1, (items.length / size).ceil()),
        'per_page': size,
        'total': items.length,
      },
    );
  }

  // ---- what the signed-in user saved, on this phone

  /// Null for guests: they have no favorites or ratings.
  Future<String?> _userId() async {
    if (await _storage.getToken() == null) return null;
    final user = await _storage.getUser();
    if (user == null) return null;
    return JsonRead.stringOrNull((jsonDecode(user) as Map)['id']);
  }

  Future<_UserData> _userData() async {
    try {
      final id = await _userId();
      final saved = id == null ? null : await _storage.getCatalogData(id);
      return _UserData.decode(saved);
    } catch (_) {
      return _UserData.decode(null); // unreadable: start fresh
    }
  }

  Future<void> _lastChange = Future.value();

  /// One change at a time, so two quick taps cannot overwrite each other.
  Future<void> _change(void Function(_UserData data) edit) {
    final change = _lastChange.then((_) async {
      final id = await _userId();
      if (id == null) {
        throw const ApiException('Unauthenticated.', statusCode: 401);
      }
      final data = await _userData();
      edit(data);
      await _storage.setCatalogData(id, data.encode());
    });
    _lastChange = change.catchError((_) {});
    return change;
  }
}

class _UserData {
  /// Place names in the file, newest first.
  final List<String> favorites;

  /// Place name -> {stars, comment}.
  final Map<String, dynamic> ratings;

  _UserData(this.favorites, this.ratings);

  factory _UserData.decode(String? source) {
    final json = source == null ? null : JsonRead.map(jsonDecode(source));
    final favorites = json?['favorites'];
    return _UserData(
      favorites is List ? favorites.map((e) => '$e').toList() : [],
      JsonRead.map(json?['ratings']) ?? {},
    );
  }

  String encode() => jsonEncode({'favorites': favorites, 'ratings': ratings});
}
