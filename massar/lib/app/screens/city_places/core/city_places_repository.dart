import 'package:massar/app/screens/city_places/core/city_places_service.dart';

class CityPlacesRepository {
  final CityPlacesService service;

  CityPlacesRepository({required this.service});

  Future<CityPlacesPage> getPage(
    int provinceId, {
    String? type,
    String? query,
    int page = 1,
  }) =>
      service.fetchPage(provinceId, type: type, query: query, page: page);
}
