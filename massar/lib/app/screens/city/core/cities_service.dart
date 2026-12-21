import 'package:massar/app/core/network/dio_service.dart';
import 'package:massar/app/core/model/models.dart';

class CitiesService {
  final DioService dioService;
  CitiesService(this.dioService);

  Future<ProvinceData?> fetchProvinceById(int id) async {
    final response = await dioService.get(
      // All its places, for the city's map.
      '/api/provinces/$id?places_limit=100',
      // Sends the login token when there is one, so each place comes back
      // with this user's is_favorite.
      requiresAuth: true,
    );

    if (response != null &&
        response['data'] != null &&
        response['data']['province'] != null) {
     
      return ProvinceData.fromJson(response['data']);
    }

    return null;
  }
}
