import 'package:massar/app/screens/place_rating/core/place_rating_service.dart';

class PlaceRatingRepository {
  final PlaceRatingService service;

  PlaceRatingRepository({required this.service});

  Future<RatingSummary> save(int placeId, int stars, {String? comment}) =>
      service.save(placeId, stars, comment);

  Future<RatingSummary> remove(int placeId) => service.remove(placeId);
}
