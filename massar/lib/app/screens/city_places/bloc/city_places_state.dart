import 'package:equatable/equatable.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/network/network_status.dart';

class CityPlacesState extends Equatable {
  /// null = all types.
  final String? type;
  final String query;
  final List<Place> places;

  /// Last page loaded, and the last one there is.
  final int page;
  final int lastPage;

  /// Places matching the current filter and search.
  final int total;

  /// `all`, `restaurant`, `hotel` for the whole city (filter chip numbers).
  final Map<String, int> counts;

  /// The first page: [NetworkStatus.inProgress] shows the skeleton,
  /// [NetworkStatus.failure] the error screen.
  final NetworkStatus status;

  /// A next page is loading / failed to load (the list stays as it is).
  final bool loadingMore;
  final bool loadMoreFailed;

  const CityPlacesState({
    this.type,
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
    String? Function()? type,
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
        type: type != null ? type() : this.type,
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
        type,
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
