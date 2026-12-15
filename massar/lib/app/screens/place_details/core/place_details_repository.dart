import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/screens/place_details/core/place_details_service.dart';

class PlaceDetailsRepository {
  final PlaceDetailsService service;

  PlaceDetailsRepository({required this.service});

  Future<Place?> getPlace(int id) => service.fetchPlace(id);
}
