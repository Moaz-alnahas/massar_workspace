import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/screens/search/bloc/search_event.dart';
import 'package:massar/app/screens/search/bloc/search_state.dart';
import 'package:massar/app/screens/search/core/search_repo.dart';
import 'package:massar/app/screens/search/core/search_model.dart';

class SearchBloc extends Bloc<SearchEvent, SearchState> {
  final SearchRepository _searchRepository;

  SearchBloc({required SearchRepository searchRepository})
      : _searchRepository = searchRepository,
        super(const SearchState()) {
    on<SearchStartedEvent>(searchStartedEvent);
    on<SearchSubmittedEvent>(searchSubmittedEvent);
    on<LoadMoreSearchEvent>(loadMoreSearchEvent);
  }

  Future<void> searchStartedEvent(
      SearchStartedEvent event, Emitter<SearchState> emit) async {
    await _runSearch(state.filters, emit);
  }

  Future<void> searchSubmittedEvent(
      SearchSubmittedEvent event, Emitter<SearchState> emit) async {
    await _runSearch(event.filters, emit);
  }

  Future<void> _runSearch(
      SearchFilters filters, Emitter<SearchState> emit) async {
    emit(state.copyWith(
      status: NetworkStatus.inProgress,
      filters: filters,
      isLoadingMore: false,
      clearError: true,
    ));

    try {
      // The cities for the dropdown are only fetched the first time.
      final (result, provinces) = await (
        _searchRepository.searchPlaces(filters),
        state.provinces.isEmpty
            ? _searchRepository.getProvinces()
            : Future.value(state.provinces),
      ).wait;

      // A newer search replaced this one while it was in flight: drop it.
      if (state.filters != filters) return;

      // An empty result is still a success ("No results"), not a failure.
      emit(state.copyWith(
        status: NetworkStatus.success,
        places: result.places,
        pagination: result.pagination,
        provinces: provinces,
      ));
    } catch (e) {
      if (state.filters != filters) return;

      emit(state.copyWith(
        status: NetworkStatus.failure,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> loadMoreSearchEvent(
      LoadMoreSearchEvent event, Emitter<SearchState> emit) async {
    if (!state.status.isSuccess ||
        state.isLoadingMore ||
        !state.pagination.hasMore) {
      return;
    }

    final filters = state.filters;
    emit(state.copyWith(isLoadingMore: true, clearError: true));

    try {
      final result = await _searchRepository.searchPlaces(
        filters,
        page: state.pagination.currentPage + 1,
      );

      if (state.filters != filters) return;

      // Pages are sorted server-side; ties can shift between pages, so skip
      // anything already shown instead of listing a place twice.
      final shownIds = state.places.map((p) => p.id).toSet();
      final newPlaces =
          result.places.where((p) => !shownIds.contains(p.id)).toList();

      emit(state.copyWith(
        places: [...state.places, ...newPlaces],
        pagination: result.pagination,
        isLoadingMore: false,
      ));
    } catch (e) {
      if (state.filters != filters) return;

      // Keep the results already on screen; only report the failure.
      emit(state.copyWith(
        isLoadingMore: false,
        errorMessage: e.toString(),
      ));
    }
  }
}
