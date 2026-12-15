import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/network/dio_service.dart';

/// `GET /api/offers` (newest first, each with its restaurant) and
/// `GET /api/provinces`.
class OfferService {
  final DioService dioService;

  OfferService(this.dioService);

  Future<List<OfferData>> fetchOffers() async {
    final response = await dioService.get('/api/offers');
    final data = response is Map ? response['data'] : null;
    return JsonRead.mapList(data).map(OfferData.fromJson).toList();
  }

  /// `GET /api/places/top-rated?type=...`: best rated first.
  Future<List<Place>> fetchTopRated(String type, {int limit = 10}) async {
    final response = await dioService.get(
      '/api/places/top-rated?type=$type&limit=$limit',
      requiresAuth: true,
    );
    final data = response is Map ? response['data'] : null;
    return JsonRead.mapList(data).map(Place.fromJson).toList();
  }

  Future<List<ProvinceData>> fetchProvinces() async {
    final response = await dioService.get('/api/provinces');
    final data = response is Map ? response['data'] : null;
    return JsonRead.mapList(data).map(ProvinceData.fromJson).toList();
  }
}
