// offer_repository.dart

import 'package:massar/app/presentation/pages/home_page/core/offers_service.dart';
import 'package:massar/app/presentation/pages/home_page/model/offers_model.dart';

class OfferRepository {
  final OfferService service;

  OfferRepository({required this.service});

  Future<List<OfferData>> getOffers() async {
    return await service.fetchOffers();
  }
}
