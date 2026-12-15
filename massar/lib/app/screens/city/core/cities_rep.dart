// offer_repository.dart

import 'package:massar/app/screens/city/core/cities_service.dart';
import 'package:massar/app/core/model/models.dart';

class CitiesRepository {
  final CitiesService service;

  CitiesRepository({required this.service});

  Future<ProvinceData?> getProvinceById(int id) async {
    return await service.fetchProvinceById(id);
  }
}
