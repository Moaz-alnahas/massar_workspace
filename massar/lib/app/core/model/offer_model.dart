import 'package:massar/app/core/model/json_read.dart';
import 'package:massar/app/core/model/place_model.dart';

/// A discount a restaurant (or a whole city) offers.
///
/// [price] is the normal price and [discount] the percentage taken off it,
/// so the customer pays [finalPrice].
class OfferData {
  final int id;
  final String title;
  final String description;

  /// The English texts, when the offer has them.
  final String? titleEn;
  final String? descriptionEn;
  final String image;

  /// Percent, 0-100.
  final double discount;
  final double price;

  /// The restaurant the offer belongs to, when it belongs to one.
  final int? placeId;
  final Place? place;

  /// The city, for a city-wide offer.
  final int? provinceId;
  final String? provinceName;
  final String? provinceNameEn;

  const OfferData({
    required this.id,
    required this.title,
    required this.description,
    required this.image,
    required this.discount,
    required this.price,
    this.titleEn,
    this.descriptionEn,
    this.placeId,
    this.place,
    this.provinceId,
    this.provinceName,
    this.provinceNameEn,
  });

  /// The text for the app's language: the English one in English when the
  /// offer has it.
  String titleFor({required bool arabic}) => arabic ? title : titleEn ?? title;
  String descriptionFor({required bool arabic}) =>
      arabic ? description : descriptionEn ?? description;
  String? provinceNameFor({required bool arabic}) =>
      arabic ? provinceName : provinceNameEn ?? provinceName;

  double get finalPrice => price * (1 - discount.clamp(0, 100) / 100);
  double get saving => price - finalPrice;

  /// Opens a restaurant when tapped.
  int? get targetPlaceId => placeId ?? place?.id;

  factory OfferData.fromJson(Map<String, dynamic> json) {
    final placeJson = JsonRead.map(json['place']);
    final province = JsonRead.map(json['province']);
    final place = placeJson != null && placeJson['id'] != null
        ? Place.fromJson(placeJson)
        : null;
    return OfferData(
      id: JsonRead.toInt(json['id']),
      title: JsonRead.string(json['title']),
      description: JsonRead.string(json['description']),
      titleEn: JsonRead.stringOrNull(json['title_en']),
      descriptionEn: JsonRead.stringOrNull(json['description_en']),
      image: JsonRead.string(json['image']),
      discount: JsonRead.toDouble(json['discount']),
      price: JsonRead.toDouble(json['price']),
      placeId: JsonRead.toIntOrNull(json['place_id']) ?? place?.id,
      place: place,
      provinceId: JsonRead.toIntOrNull(json['province_id'] ?? province?['id']),
      provinceName: JsonRead.stringOrNull(province?['name']),
      provinceNameEn: JsonRead.stringOrNull(province?['name_en']),
    );
  }
}

/// "12" for 12.0 and "12.5" for 12.5: prices and percentages without
/// trailing zeros.
String formatNumber(num value) =>
    value.toDouble().toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
