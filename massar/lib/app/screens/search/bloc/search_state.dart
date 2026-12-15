import 'package:equatable/equatable.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/screens/search/core/search_model.dart';

class SearchState extends Equatable {
  final NetworkStatus status;
  final List<Place> places;
  final List<ProvinceData> provinces;
  final SearchFilters filters;
  final SearchPagination pagination;
  final bool isLoadingMore;
  final String? errorMessage;

  const SearchState({
    this.status = NetworkStatus.inProgress,
    this.places = const [],
    this.provinces = const [],
    this.filters = const SearchFilters(),
    this.pagination = const SearchPagination(),
    this.isLoadingMore = false,
    this.errorMessage,
  });

  SearchState copyWith({
    NetworkStatus? status,
    List<Place>? places,
    List<ProvinceData>? provinces,
    SearchFilters? filters,
    SearchPagination? pagination,
    bool? isLoadingMore,
    String? errorMessage,
    bool clearError = false,
  }) {
    return SearchState(
      status: status ?? this.status,
      places: places ?? this.places,
      provinces: provinces ?? this.provinces,
      filters: filters ?? this.filters,
      pagination: pagination ?? this.pagination,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        places,
        provinces,
        filters,
        pagination,
        isLoadingMore,
        errorMessage,
      ];
}
