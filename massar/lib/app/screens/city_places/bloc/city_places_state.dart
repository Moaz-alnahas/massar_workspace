import 'package:equatable/equatable.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/network/network_status.dart';

class CityPlacesState extends Equatable {
  /// null = all categories.
  final String? category;
  final String query;
  final List<Place> places;

  /// Last page loaded, and the last one there is.
  final int page;
  final int lastPage;

  /// Places matching the current filter and search.
  final int total;

  /// `all` and each category, for the whole city.
  final Map<String, int> counts;

  /// The first page: [NetworkStatus.inProgress] shows the skeleton,
  /// [NetworkStatus.failure] the error screen.
  final NetworkStatus status;

  /// A next page is loading / failed to load (the list stays as it is).
  final bool loadingMore;
  final bool loadMoreFailed;

  const CityPlacesState({
    this.category,
    this.query = '',
    this.places = const [],
    this.page = 0,
    this.lastPage = 1,
    this.total = 0,
    this.counts = const {},
    this.status = NetworkStatus.initial,
    this.loadingMore = false,
    this.loadMoreFailed = false,
  });

  bool get hasMore => page < lastPage;

  CityPlacesState copyWith({
    String? Function()? category,
    String? query,
    List<Place>? places,
    int? page,
    int? lastPage,
    int? total,
    Map<String, int>? counts,
    NetworkStatus? status,
    bool? loadingMore,
    bool? loadMoreFailed,
  }) =>
      CityPlacesState(
        category: category != null ? category() : this.category,
        query: query ?? this.query,
        places: places ?? this.places,
        page: page ?? this.page,
        lastPage: lastPage ?? this.lastPage,
        total: total ?? this.total,
        counts: counts ?? this.counts,
        status: status ?? this.status,
        loadingMore: loadingMore ?? this.loadingMore,
        loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
      );

  @override
  List<Object?> get props => [
        category,
        query,
        places,
        page,
        lastPage,
        total,
        counts,
        status,
        loadingMore,
        loadMoreFailed,
      ];
}
