import 'package:massar/app/core/network/dio_service.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/screens/search/core/search_model.dart';

class SearchService {
  final DioService dioService;

  SearchService(this.dioService);

  Future<SearchResult> search(SearchFilters filters, {int page = 1}) async {
    // Uri encodes the query (Arabic included) for us.
    final query = Uri(queryParameters: filters.toQueryParameters(page: page))
        .query;

    final response = await dioService.get(
      '/api/search?$query',
      // Sends the token when signed in, for each place's is_favorite.
      requiresAuth: true,
    );

    if (response != null && response['data'] != null) {
      return SearchResult.fromJson(response['data']);
    }

    return const SearchResult();
  }

  Future<List<ProvinceData>> fetchProvinces() async {
    final response = await dioService.get('/api/provinces');

    if (response != null && response['data'] != null) {
      return List<ProvinceData>.from(
        response['data'].map(
          (x) => ProvinceData.fromJson(x),
        ),
      );
    }

    return [];
  }
}
