import 'dart:convert';

import 'package:massar/app/core/model/models.dart';

/// Massar's own data file (`assets/data/massar_data.json`): governorates,
/// places and offers, turned into the same JSON the API sends, so every
/// service and model reads it unchanged.
///
/// Ids: the file names things ("umayyad_mosque"), the app counts them, so an
/// item's id is its position in the file, starting at 1. What the user saves
/// is kept under the name ([slugOf]), so reordering the file is safe.
class BundledCatalog {
  static const asset = 'assets/data/massar_data.json';

  final List<Map<String, dynamic>> _governorates;
  final List<Map<String, dynamic>> _rawPlaces;
  final List<Map<String, dynamic>> _offers;

  BundledCatalog._(this._governorates, this._rawPlaces, this._offers);

  factory BundledCatalog.parse(String source) {
    final json = JsonRead.map(jsonDecode(source)) ?? const {};
    return BundledCatalog._(
      JsonRead.mapList(json['governorates']),
      JsonRead.mapList(json['places']),
      JsonRead.mapList(json['offers']),
    );
  }

  static final _hours = RegExp(r'^(\d{1,2}:\d{2})\s*-\s*(\d{1,2}:\d{2})$');

  static int _idOf(List<Map<String, dynamic>> items, Object? slug) =>
      items.indexWhere((e) => e['id'] == slug) + 1;

  String slugOf(int placeId) => _rawPlaces[placeId - 1]['id'] as String;

  bool hasPlace(int id) => id >= 1 && id <= _rawPlaces.length;

  // ---- governorates

  late final List<Map<String, dynamic>> provinces = [
    for (final (i, g) in _governorates.indexed)
      {
        'id': i + 1,
        'name': g['name_ar'],
        'name_en': g['name_en'],
        'image': g['cover_image'],
        'description': g['tagline_ar'],
        'description_en': g['tagline_en'],
        'places_count':
            _rawPlaces.where((p) => p['governorate_id'] == g['id']).length,
      },
  ];

  // ---- places

  late final List<Map<String, dynamic>> places = [
    for (final (i, p) in _rawPlaces.indexed) _place(i + 1, p),
  ];

  Map<String, dynamic> _place(int id, Map<String, dynamic> p) {
    final hours = JsonRead.string(p['opening_hours']).trim();
    final range = _hours.firstMatch(hours);
    final position = JsonRead.map(p['coordinates']);
    final provinceId = _idOf(_governorates, p['governorate_id']);
    final province = provinceId == 0 ? null : provinces[provinceId - 1];
    final image = JsonRead.stringOrNull(p['image_local']);

    return {
      'id': id,
      'name': p['name_ar'],
      'name_en': p['name_en'],
      'type': p['category_id'] == PlaceCategory.restaurantsCafes
          ? 'restaurant'
          : 'landmark',
      'category': p['category_id'],
      'era': p['era'],
      'address': p['location'],
      'short_description': p['short_description'],
      'description': p['full_description'],
      'highlights': p['highlights'],
      'best_time_to_visit': p['best_time_to_visit'],
      'era_en': p['era_en'],
      'address_en': p['location_en'],
      'short_description_en': p['short_description_en'],
      'description_en': p['full_description_en'],
      'highlights_en': p['highlights_en'],
      'best_time_to_visit_en': p['best_time_to_visit_en'],
      'images': [if (image != null) image],
      'price_label': p['price_range'],
      'opening_time': range?.group(1),
      'closing_time': range?.group(2),
      'hours_label': range == null ? hours : null,
      'rating_avg': p['rating'],
      'ratings_count': p['reviews_count'],
      'phone': p['phone'],
      'latitude': position?['lat'],
      'longitude': position?['lng'],
      'province_id': provinceId,
      'province': province == null
          ? null
          : {
              'id': provinceId,
              'name': province['name'],
              'name_en': province['name_en'],
            },
    };
  }

  // ---- offers

  /// Offers still running on [today].
  List<Map<String, dynamic>> offers({DateTime? today}) {
    final now = today ?? DateTime.now();
    return [
      for (final (i, o) in _offers.indexed)
        if (JsonRead.toBool(o['is_active']) && !_expired(o['valid_until'], now))
          _offer(i + 1, o),
    ];
  }

  static bool _expired(dynamic validUntil, DateTime now) {
    final last = DateTime.tryParse(JsonRead.string(validUntil));
    // Valid through the whole of its last day.
    return last != null && !now.isBefore(last.add(const Duration(days: 1)));
  }

  Map<String, dynamic> _offer(int id, Map<String, dynamic> o) {
    final placeId = _idOf(_rawPlaces, o['place_id']);
    return {
      'id': id,
      'title': o['title_ar'],
      'description': o['subtitle_ar'],
      'title_en': o['title_en'],
      'description_en': o['subtitle_en'],
      'image': o['banner_image'],
      'discount': o['discount_percentage'],
      'price': 0,
      'place_id': placeId == 0 ? null : placeId,
      'place': placeId == 0 ? null : places[placeId - 1],
      'province_id': _idOf(_governorates, o['governorate_id']),
    };
  }

  // ---- search

  /// Lower case, and the Arabic letters people type interchangeably (أ/ا,
  /// ة/ه, ى/ي) made equal, without the short vowels.
  static String normalize(String text) => text
      .toLowerCase()
      .replaceAll(RegExp('[\u064B-\u0652\u0640]'), '')
      .replaceAll(RegExp('[أإآ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .trim();

  static bool matches(Map<String, dynamic> place, String query) {
    final wanted = normalize(query);
    if (wanted.isEmpty) return true;
    return [
      'name',
      'name_en',
      'address',
      'address_en',
      'short_description',
      'short_description_en',
    ].any((key) => normalize(JsonRead.string(place[key])).contains(wanted));
  }
}
