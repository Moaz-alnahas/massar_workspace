import 'package:dio/dio.dart';
import 'package:massar/app/core/network/dio_service.dart';
import 'package:massar/app/screens/place_rating/core/place_rating_repository.dart';
import 'package:massar/app/screens/place_rating/core/place_rating_service.dart';

/// A rating repository that answers from closures instead of the API.
class FakeRatingRepository extends PlaceRatingRepository {
  FakeRatingRepository()
      : super(service: PlaceRatingService(DioService(Dio())));

  final List<(int placeId, int stars, String? comment)> saveCalls = [];
  final List<int> removeCalls = [];

  Future<RatingSummary> Function(int placeId, int stars, String? comment)
      onSave = (_, stars, comment) async => RatingSummary(
            average: stars.toDouble(),
            count: 1,
            myRating: stars,
            myComment: comment,
          );

  Future<RatingSummary> Function(int placeId) onRemove =
      (_) async => const RatingSummary(average: 0, count: 0);

  @override
  Future<RatingSummary> save(int placeId, int stars, {String? comment}) {
    saveCalls.add((placeId, stars, comment));
    return onSave(placeId, stars, comment);
  }

  @override
  Future<RatingSummary> remove(int placeId) {
    removeCalls.add(placeId);
    return onRemove(placeId);
  }
}
