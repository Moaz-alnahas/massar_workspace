import 'package:dio/dio.dart';
import 'package:massar/app/core/network/dio_service.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/screens/search/core/search_repo.dart';
import 'package:massar/app/screens/search/core/search_service.dart';
import 'package:massar/app/screens/search/core/search_model.dart';

class FakeSearchRepository extends SearchRepository {
  FakeSearchRepository() : super(service: SearchService(DioService(Dio())));

  final List<({SearchFilters filters, int page})> calls = [];
  int provinceCalls = 0;

  Future<SearchResult> Function(SearchFilters filters, int page) onSearch =
      (_, __) async => const SearchResult();
  Future<List<ProvinceData>> Function() onProvinces = () async => [];

  @override
  Future<SearchResult> searchPlaces(SearchFilters filters,
      {int page = 1}) async {
    calls.add((filters: filters, page: page));
    return onSearch(filters, page);
  }

  @override
  Future<List<ProvinceData>> getProvinces() async {
    provinceCalls++;
    return onProvinces();
  }
}

Place place(int id, {String name = 'Place', List<String> images = const []}) =>
    Place.fromJson({
      'id': id,
      'name': '$name $id',
      'type': 'restaurant',
      'description': 'desc',
      'images': images,
      'min_price': '100.00',
      'max_price': '200.00',
      'opening_time': '2026-10-31T09:00:00.000000Z',
      'closing_time': '2026-10-31T23:00:00.000000Z',
      'rating': 4,
      'created_at': '2026-10-01T00:00:00.000000Z',
      'updated_at': '2026-10-01T00:00:00.000000Z',
    });

ProvinceData province(int id, String name) => ProvinceData(
      id: id,
      name: name,
      image: '',
      description: '',
      placesCount: 0,
      places: const [],
      createdAt: '',
      updatedAt: '',
    );

SearchResult page(List<int> ids,
        {int current = 1, int last = 1, int? total}) =>
    SearchResult(
      places: ids.map((id) => place(id)).toList(),
      pagination: SearchPagination(
        currentPage: current,
        lastPage: last,
        total: total ?? ids.length,
      ),
    );
