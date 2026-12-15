import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/screens/favorites/core/favorites_service.dart';

class FavoritesRepository {
  final FavoritesService service;

  FavoritesRepository({required this.service});

  Future<List<Place>> getFavorites() => service.fetchFavorites();

  Future<void> add(int placeId) => service.addFavorite(placeId);

  Future<void> remove(int placeId) => service.removeFavorite(placeId);
}
