import 'package:equatable/equatable.dart';
import 'package:massar/app/core/model/models.dart';

/// Everything the user can change on the search screen.
/// Immutable on purpose: the bloc compares filters to drop stale responses.
class SearchFilters extends Equatable {
  final String query;
  final String? category; // a PlaceCategory, or null (all)
  final int? provinceId; // null (all cities)
  final String sortBy; // rating | name
  final String sortOrder; // asc | desc

  const SearchFilters({
    this.query = '',
    this.category,
    this.provinceId,
    this.sortBy = 'rating',
    this.sortOrder = 'desc',
  });

  SearchFilters withQuery(String value) => SearchFilters(
        query: value,
        category: category,
        provinceId: provinceId,
        sortBy: sortBy,
        sortOrder: sortOrder,
      );

  SearchFilters withCategory(String? value) => SearchFilters(
        query: query,
        category: value,
        provinceId: provinceId,
        sortBy: sortBy,
        sortOrder: sortOrder,
      );

  SearchFilters withProvince(int? value) => SearchFilters(
        query: query,
        category: category,
        provinceId: value,
        sortBy: sortBy,
        sortOrder: sortOrder,
      );

  SearchFilters withSort(String by, String order) => SearchFilters(
        query: query,
        category: category,
        provinceId: provinceId,
        sortBy: by,
        sortOrder: order,
      );

  /// Only sends what the user actually chose (the API treats missing = all).
  Map<String, String> toQueryParameters({int page = 1}) {
    var term = query.trim();
    if (term.length > 255) term = term.substring(0, 255);

    return {
      if (term.isNotEmpty) 'query': term,
      if (category != null) 'category': category!,
      if (provinceId != null) 'province_id': provinceId.toString(),
      'sort_by': sortBy,
      'sort_order': sortOrder,
      'page': page.toString(),
    };
  }

  @override
  List<Object?> get props => [query, category, provinceId, sortBy, sortOrder];
}

class SearchPagination extends Equatable {
  final int currentPage;
  final int lastPage;
  final int perPage;
  final int total;

  const SearchPagination({
    this.currentPage = 1,
    this.lastPage = 1,
    this.perPage = 15,
    this.total = 0,
  });

  bool get hasMore => currentPage < lastPage;

  factory SearchPagination.fromJson(Map<String, dynamic> json) {
    return SearchPagination(
      currentPage: json['current_page'] ?? 1,
      lastPage: json['last_page'] ?? 1,
      perPage: json['per_page'] ?? 15,
      total: json['total'] ?? 0,
    );
  }

  @override
  List<Object?> get props => [currentPage, lastPage, perPage, total];
}

/// One page of results: `data.data` + `data.pagination` of `GET /api/search`.
class SearchResult {
  final List<Place> places;
  final SearchPagination pagination;

  const SearchResult({
    this.places = const [],
    this.pagination = const SearchPagination(),
  });

  factory SearchResult.fromJson(Map<String, dynamic> json) {
    return SearchResult(
      places: json['data'] != null
          ? List<Place>.from(json['data'].map((x) => Place.fromJson(x)))
          : [],
      pagination: json['pagination'] != null
          ? SearchPagination.fromJson(json['pagination'])
          : const SearchPagination(),
    );
  }
}
