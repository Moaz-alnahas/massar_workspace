import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/network/dio_service.dart';

/// `GET /api/places/{id}`: one place with its offers. The login token is
/// sent when there is one so `is_favorite` is the user's own.
class PlaceDetailsService {
  final DioService dioService;

  PlaceDetailsService(this.dioService);

  Future<Place?> fetchPlace(int id) async {
    final response =
        await dioService.get('/api/places/$id', requiresAuth: true);

    final data = response is Map ? JsonRead.map(response['data']) : null;
    if (data == null || data['id'] == null) return null;
    return Place.fromJson(data);
  }
}
