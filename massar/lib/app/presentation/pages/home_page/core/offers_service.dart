// offer_service.dart
import 'package:massar/app/core/network/dio_service.dart';
import 'package:massar/app/presentation/pages/home_page/model/offers_model.dart';

class OfferService {
  final DioService dioService;

  OfferService(this.dioService);

  Future<List<OfferData>> fetchOffers() async {
    try {
      final response = await dioService.get('/api/offers');

      if (response != null && response['data'] != null) {
        return List<OfferData>.from(
          response['data'].map((x) => OfferData.fromJson(x)),
        );
      }
      return [];
    } catch (e) {
      throw Exception('Failed to fetch offers: $e');
    }
  }
}
