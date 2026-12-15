import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/screens/search/core/search_service.dart';
import 'package:massar/app/screens/search/core/search_model.dart';

class SearchRepository {
  final SearchService service;

  SearchRepository({required this.service});

  Future<SearchResult> searchPlaces(SearchFilters filters,
      {int page = 1}) async {
    return await service.search(filters, page: page);
  }

  Future<List<ProvinceData>> getProvinces() async {
    return await service.fetchProvinces();
  }
}
