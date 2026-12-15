import 'package:massar/app/core/model/json_read.dart';
import 'package:massar/app/core/model/offer_model.dart';
import 'package:massar/app/core/model/place_model.dart';

/// A city (province). The list endpoint sends the city alone; the details
/// endpoint wraps it as `{province, places, offers}`.
class ProvinceData {
  final int id;
  final String name;
  final String? nameEn;
  final String image;
  final String description;
  final String? descriptionEn;
  final int placesCount;

  /// How many of [placesCount] are restaurants / hotels (null when the API
  /// did not send them).
  final int? restaurantsCount;
  final int? hotelsCount;
  final List<Place> places;
  final List<OfferData> offers;
  final String createdAt;
  final String updatedAt;

  const ProvinceData({
    required this.id,
    required this.name,
    this.nameEn,
    required this.image,
    required this.description,
    this.descriptionEn,
    required this.placesCount,
    this.restaurantsCount,
    this.hotelsCount,
    required this.places,
    this.offers = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  /// The name for the app's language (English one in English when set).
  String nameFor({required bool arabic}) =>
      !arabic && nameEn != null && nameEn!.trim().isNotEmpty ? nameEn! : name;

  /// The description for the app's language (English one in English when
  /// set).
  String descriptionFor({required bool arabic}) =>
      !arabic && descriptionEn != null && descriptionEn!.trim().isNotEmpty
          ? descriptionEn!
          : description;

  factory ProvinceData.fromJson(Map<String, dynamic> json) {
    final province = JsonRead.map(json['province']) ?? json;
    final places =
        JsonRead.mapList(json['places']).map(Place.fromJson).toList();

    return ProvinceData(
      id: JsonRead.toInt(province['id']),
      name: JsonRead.string(province['name']),
      nameEn: JsonRead.stringOrNull(province['name_en']),
      image: JsonRead.string(province['image']),
      description: JsonRead.string(province['description']),
      descriptionEn: JsonRead.stringOrNull(province['description_en']),
      restaurantsCount: JsonRead.toIntOrNull(province['restaurants_count']),
      hotelsCount: JsonRead.toIntOrNull(province['hotels_count']),
      placesCount: province['places_count'] != null
          ? JsonRead.toInt(province['places_count'])
          : places.length,
      places: places,
      offers: JsonRead.mapList(json['offers']).map(OfferData.fromJson).toList(),
      createdAt: JsonRead.string(province['created_at']),
      updatedAt: JsonRead.string(province['updated_at']),
    );
  }
}
