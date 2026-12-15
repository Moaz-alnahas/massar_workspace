import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/screens/home/core/home_page_service.dart';

class OfferRepository {
  final OfferService service;

  OfferRepository({required this.service});

  Future<List<OfferData>> getOffers() => service.fetchOffers();

  Future<List<ProvinceData>> getProvinces() => service.fetchProvinces();

  Future<List<Place>> getTopRated(String type) => service.fetchTopRated(type);
}
