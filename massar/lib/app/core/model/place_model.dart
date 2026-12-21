import 'package:massar/app/core/model/json_read.dart';
import 'package:massar/app/core/model/offer_model.dart';
import 'package:massar/app/core/model/place_category.dart';

/// A landmark, souq, restaurant..., as `GET /api/places/{id}` (and the lists that
/// embed places) return it.
class Place {
  final int id;
  final String name;

  /// English name when the place has one (imported places often do).
  final String? nameEn;

  /// Street address, when known.
  final String? address;

  /// `restaurant` or `landmark`.
  final String type;

  /// One of [PlaceCategory], or null when the API did not send it.
  final String? category;

  /// "Umayyad period (705 - 715)", when known.
  final String? era;

  /// One or two lines for lists; [description] is the full text.
  final String? shortDescription;
  final List<String> highlights;
  final String? bestTimeToVisit;

  /// The price in words ("Free", "\$\$"), for places without exact prices.
  final String? priceLabel;

  /// The hours in words ("Open 24 hours"), for places without exact times.
  final String? hoursLabel;
  final String description;

  /// English description, when the place has one.
  final String? descriptionEn;

  /// The English texts, when the place has them.
  final String? eraEn;
  final String? addressEn;
  final String? shortDescriptionEn;
  final String? bestTimeToVisitEn;
  final List<String> highlightsEn;

  /// Relative `/storage/...` paths (see `imageUrl`).
  final List<String> images;
  final String minPrice;
  final String maxPrice;

  /// "HH:mm", or null when the API did not send it.
  final String? openingTime;
  final String? closingTime;

  /// Average stars (0 when nobody rated yet).
  final double rating;

  /// How many people rated it.
  final int ratingsCount;

  /// The signed-in user's own stars and comment; null when they have not
  /// rated it (or are signed out).
  final int? myRating;
  final String? myComment;

  /// The number to call, or null when the place has none yet.
  final String? phone;

  /// Where the place is; both null until an admin sets its location.
  final double? latitude;
  final double? longitude;

  final int? provinceId;
  final String? provinceName;
  final String? provinceNameEn;

  /// Only filled by the place details endpoint.
  final List<OfferData> offers;

  /// Mutable on purpose: the favorites bloc flips it optimistically.
  bool isFavorite;

  Place({
    required this.id,
    required this.name,
    required this.type,
    required this.description,
    required this.images,
    required this.minPrice,
    required this.maxPrice,
    required this.isFavorite,
    required this.rating,
    this.category,
    this.era,
    this.shortDescription,
    this.highlights = const [],
    this.bestTimeToVisit,
    this.priceLabel,
    this.hoursLabel,
    this.ratingsCount = 0,
    this.myRating,
    this.myComment,
    this.nameEn,
    this.descriptionEn,
    this.eraEn,
    this.addressEn,
    this.shortDescriptionEn,
    this.bestTimeToVisitEn,
    this.highlightsEn = const [],
    this.address,
    this.openingTime,
    this.closingTime,
    this.phone,
    this.latitude,
    this.longitude,
    this.provinceId,
    this.provinceName,
    this.provinceNameEn,
    this.offers = const [],
  });

  bool get isRestaurant => type == 'restaurant';

  /// What a list card says under the name.
  String summaryFor({required bool arabic}) =>
      _pick(arabic, shortDescription, shortDescriptionEn) ??
      descriptionFor(arabic: arabic);

  String? eraFor({required bool arabic}) => _pick(arabic, era, eraEn);

  String? addressFor({required bool arabic}) =>
      _pick(arabic, address, addressEn);

  String? bestTimeFor({required bool arabic}) =>
      _pick(arabic, bestTimeToVisit, bestTimeToVisitEn);

  List<String> highlightsFor({required bool arabic}) =>
      !arabic && highlightsEn.isNotEmpty ? highlightsEn : highlights;

  /// The English text in English when there is one, otherwise the usual one.
  static String? _pick(bool arabic, String? text, String? english) =>
      arabic ? text : english ?? text;

  bool get hasPhone => phone != null && phone!.trim().isNotEmpty;

  /// The name for the app's language: the English one in English when the
  /// place has it, otherwise [name].
  String nameFor({required bool arabic}) =>
      !arabic && nameEn != null && nameEn!.isNotEmpty ? nameEn! : name;

  /// The description for the app's language (English one in English when
  /// the place has it).
  String descriptionFor({required bool arabic}) =>
      !arabic && descriptionEn != null && descriptionEn!.trim().isNotEmpty
          ? descriptionEn!
          : description;

  /// The city's name for the app's language, or null when unknown.
  String? provinceNameFor({required bool arabic}) =>
      !arabic && provinceNameEn != null && provinceNameEn!.isNotEmpty
          ? provinceNameEn
          : provinceName;

  /// False when the place has no prices (imported places): screens then
  /// show "Not specified" instead of zero.
  bool get hasPrice {
    final min = double.tryParse(minPrice) ?? 0;
    final max = double.tryParse(maxPrice) ?? 0;
    return min > 0 || max > 0;
  }

  /// A copy with new rating numbers (after the user rated it).
  Place withRating({
    required double rating,
    required int ratingsCount,
    required int? myRating,
    required String? myComment,
  }) =>
      Place(
        id: id,
        name: name,
        nameEn: nameEn,
        address: address,
        type: type,
        category: category,
        era: era,
        shortDescription: shortDescription,
        highlights: highlights,
        bestTimeToVisit: bestTimeToVisit,
        priceLabel: priceLabel,
        hoursLabel: hoursLabel,
        description: description,
        descriptionEn: descriptionEn,
        eraEn: eraEn,
        addressEn: addressEn,
        shortDescriptionEn: shortDescriptionEn,
        bestTimeToVisitEn: bestTimeToVisitEn,
        highlightsEn: highlightsEn,
        images: images,
        minPrice: minPrice,
        maxPrice: maxPrice,
        isFavorite: isFavorite,
        rating: rating,
        ratingsCount: ratingsCount,
        myRating: myRating,
        myComment: myComment,
        openingTime: openingTime,
        closingTime: closingTime,
        phone: phone,
        latitude: latitude,
        longitude: longitude,
        provinceId: provinceId,
        provinceName: provinceName,
        provinceNameEn: provinceNameEn,
        offers: offers,
      );

  /// True when the place has a usable position for the map.
  bool get hasLocation {
    final lat = latitude;
    final lng = longitude;
    return lat != null &&
        lng != null &&
        lat >= -90 &&
        lat <= 90 &&
        lng >= -180 &&
        lng <= 180 &&
        !(lat == 0 && lng == 0);
  }

  static List<String> _strings(Object? json) =>
      json is List ? json.map((e) => e.toString()).toList() : const [];

  factory Place.fromJson(Map<String, dynamic> json) {
    final province = JsonRead.map(json['province']);
    return Place(
      id: JsonRead.toInt(json['id']),
      name: JsonRead.string(json['name']),
      nameEn: JsonRead.stringOrNull(json['name_en']),
      address: JsonRead.stringOrNull(json['address']),
      type: JsonRead.string(json['type']),
      category: JsonRead.stringOrNull(json['category']) ??
          (json['type'] == 'restaurant'
              ? PlaceCategory.restaurantsCafes
              : null),
      era: JsonRead.stringOrNull(json['era']),
      shortDescription: JsonRead.stringOrNull(json['short_description']),
      highlights: _strings(json['highlights']),
      bestTimeToVisit: JsonRead.stringOrNull(json['best_time_to_visit']),
      priceLabel: JsonRead.stringOrNull(json['price_label']),
      hoursLabel: JsonRead.stringOrNull(json['hours_label']),
      description: JsonRead.string(json['description']),
      descriptionEn: JsonRead.stringOrNull(json['description_en']),
      eraEn: JsonRead.stringOrNull(json['era_en']),
      addressEn: JsonRead.stringOrNull(json['address_en']),
      shortDescriptionEn: JsonRead.stringOrNull(json['short_description_en']),
      bestTimeToVisitEn: JsonRead.stringOrNull(json['best_time_to_visit_en']),
      highlightsEn: _strings(json['highlights_en']),
      images: _strings(json['images']),
      minPrice: JsonRead.string(json['min_price'], '0'),
      maxPrice: JsonRead.string(json['max_price'], '0'),
      isFavorite: JsonRead.toBool(json['is_favorite']),
      openingTime: JsonRead.time(json['opening_time']),
      closingTime: JsonRead.time(json['closing_time']),
      rating: JsonRead.toDouble(json['rating_avg'] ?? json['rating']),
      ratingsCount: JsonRead.toInt(json['ratings_count']),
      myRating: JsonRead.toIntOrNull(json['my_rating']),
      myComment: JsonRead.stringOrNull(json['my_comment']),
      phone: JsonRead.stringOrNull(json['phone']),
      latitude: JsonRead.toDoubleOrNull(json['latitude']),
      longitude: JsonRead.toDoubleOrNull(json['longitude']),
      provinceId: JsonRead.toIntOrNull(json['province_id'] ?? province?['id']),
      provinceName: JsonRead.stringOrNull(province?['name']),
      provinceNameEn: JsonRead.stringOrNull(province?['name_en']),
      offers: JsonRead.mapList(json['offers']).map(OfferData.fromJson).toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type,
        'category': category,
        'era': era,
        'short_description': shortDescription,
        'highlights': highlights,
        'best_time_to_visit': bestTimeToVisit,
        'price_label': priceLabel,
        'hours_label': hoursLabel,
        'description': description,
        'images': images,
        'min_price': minPrice,
        'max_price': maxPrice,
        'is_favorite': isFavorite,
        'opening_time': openingTime,
        'closing_time': closingTime,
        'rating': rating,
        'ratings_count': ratingsCount,
        'my_rating': myRating,
        'my_comment': myComment,
        'name_en': nameEn,
        'description_en': descriptionEn,
        'era_en': eraEn,
        'address_en': addressEn,
        'short_description_en': shortDescriptionEn,
        'best_time_to_visit_en': bestTimeToVisitEn,
        'highlights_en': highlightsEn,
        'address': address,
        'phone': phone,
        'latitude': latitude,
        'longitude': longitude,
        'province_id': provinceId,
      };
}
