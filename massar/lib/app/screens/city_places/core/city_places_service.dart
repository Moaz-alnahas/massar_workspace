import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/network/dio_service.dart';

/// One page of a city's places, with how many there are of each category.
class CityPlacesPage {
  final List<Place> places;
  final int currentPage;
  final int lastPage;
  final int total;

  /// `all` and each category's count for the whole city.
  final Map<String, int> counts;

  const CityPlacesPage({
    required this.places,
    required this.currentPage,
    required this.lastPage,
    required this.total,
    this.counts = const {},
  });

  bool get hasMore => currentPage < lastPage;

  factory CityPlacesPage.fromJson(Map<String, dynamic> json) {
    final meta = JsonRead.map(json['meta']) ?? const {};
    final counts = JsonRead.map(json['counts']) ?? const {};
    return CityPlacesPage(
      places: JsonRead.mapList(json['places']).map(Place.fromJson).toList(),
      currentPage: JsonRead.toInt(meta['current_page'], 1),
      lastPage: JsonRead.toInt(meta['last_page'], 1),
      total: JsonRead.toInt(meta['total']),
      counts: {
        for (final entry in counts.entries)
          entry.key: JsonRead.toInt(entry.value),
      },
    );
  }
}

/// `GET /api/provinces/{id}/places?category=&q=&page=&per_page=`.
class CityPlacesService {
  final DioService dioService;

  CityPlacesService(this.dioService);

  static const perPage = 20;

  Future<CityPlacesPage> fetchPage(
    int provinceId, {
    String? category,
    String? query,
    int page = 1,
  }) async {
    final params = <String, String>{
      if (category != null) 'category': category,
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      'page': '$page',
      'per_page': '$perPage',
    };
    final response = await dioService.get(
      Uri(path: '/api/provinces/$provinceId/places', queryParameters: params)
          .toString(),
      // Sends the token when signed in, for each place's is_favorite.
      requiresAuth: true,
    );
    final data = JsonRead.map(response is Map ? response['data'] : null);
    if (data == null) {
      throw Exception('Unexpected response');
    }
    return CityPlacesPage.fromJson(data);
  }
}
