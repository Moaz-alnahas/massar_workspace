import 'package:massar/app/core/model/json_read.dart';
import 'package:massar/app/core/network/dio_service.dart';

/// A place's rating numbers as the API returns them after a change.
class RatingSummary {
  final double average;
  final int count;
  final int? myRating;
  final String? myComment;

  const RatingSummary({
    required this.average,
    required this.count,
    this.myRating,
    this.myComment,
  });

  factory RatingSummary.fromJson(Map<String, dynamic> json) => RatingSummary(
        average: JsonRead.toDouble(json['rating_avg']),
        count: JsonRead.toInt(json['ratings_count']),
        myRating: JsonRead.toIntOrNull(json['my_rating']),
        myComment: JsonRead.stringOrNull(json['my_comment']),
      );
}

/// `POST` / `DELETE /api/places/{id}/rating` (signed-in users only).
class PlaceRatingService {
  final DioService dioService;

  PlaceRatingService(this.dioService);

  Future<RatingSummary> save(int placeId, int stars, String? comment) async {
    final response = await dioService.post(
      '/api/places/$placeId/rating',
      {
        'rating': stars,
        if (comment != null && comment.trim().isNotEmpty) 'comment': comment.trim(),
      },
      requiresAuth: true,
    );
    return _summary(response);
  }

  Future<RatingSummary> remove(int placeId) async {
    final response = await dioService.delete(
      '/api/places/$placeId/rating',
      requiresAuth: true,
    );
    return _summary(response);
  }

  RatingSummary _summary(dynamic response) {
    final data = response is Map ? JsonRead.map(response['data']) : null;
    if (data == null) throw Exception('Invalid rating response');
    return RatingSummary.fromJson(data);
  }
}
