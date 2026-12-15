import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/network/dio_service.dart';

/// The backend favorites API (all calls need the login token):
///
///   GET    /api/favorites?page=1&per_page=100  the user's favorite places
///   POST   /api/favorites {place_id}           add a place
///   DELETE /api/favorites/{placeId}            remove a place
class FavoritesService {
  final DioService dioService;

  FavoritesService(this.dioService);

  /// Every favorite of the signed-in user, newest first (all pages).
  Future<List<Place>> fetchFavorites() async {
    final places = <Place>[];
    var page = 1;
    var lastPage = 1;

    do {
      final response = await dioService.get(
        '/api/favorites?page=$page&per_page=100',
        requiresAuth: true,
      );

      final data = response is Map ? response['data'] : null;
      final items = data is Map ? data['data'] : null;
      if (items is List) {
        places.addAll(
          items
              .whereType<Map>()
              .map((e) => Place.fromJson(Map<String, dynamic>.from(e)))
              .map((p) => p..isFavorite = true),
        );
      }

      final pagination = data is Map ? data['pagination'] : null;
      lastPage = pagination is Map ? (pagination['last_page'] ?? 1) as int : 1;
      page++;
    } while (page <= lastPage);

    return places;
  }

  /// Adds [placeId]. "Already in favorites" (409) counts as done.
  Future<void> addFavorite(int placeId) async {
    try {
      await dioService.post(
          '/api/favorites',
          {
            'place_id': placeId,
          },
          requiresAuth: true);
    } on ApiException catch (e) {
      if (e.statusCode != 409) rethrow;
    }
  }

  /// Removes [placeId]. "Favorite not found" (404) counts as done.
  Future<void> removeFavorite(int placeId) async {
    try {
      await dioService.delete('/api/favorites/$placeId', requiresAuth: true);
    } on ApiException catch (e) {
      if (e.statusCode != 404) rethrow;
    }
  }
}
