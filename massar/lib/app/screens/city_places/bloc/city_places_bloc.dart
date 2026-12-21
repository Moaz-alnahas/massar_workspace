import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/screens/city_places/bloc/city_places_event.dart';
import 'package:massar/app/screens/city_places/bloc/city_places_state.dart';
import 'package:massar/app/screens/city_places/core/city_places_repository.dart';

/// Every place of one city, 20 at a time, filtered by category and name.
/// `locator<CityPlacesBloc>(param1: provinceId)`.
class CityPlacesBloc extends Bloc<CityPlacesEvent, CityPlacesState> {
  final CityPlacesRepository _repository;
  final int provinceId;

  /// Bumped on every new filter or search, so a slow answer for an old one
  /// is dropped instead of mixed into the new list.
  int _generation = 0;

  CityPlacesBloc({
    required CityPlacesRepository repository,
    required this.provinceId,
  })  : _repository = repository,
        super(const CityPlacesState()) {
    on<CityPlacesStarted>((event, emit) => _loadFirst(emit));
    on<CityPlacesCategoryChanged>((event, emit) async {
      if (event.category == state.category && state.status.isSuccess) return;
      emit(state.copyWith(category: () => event.category));
      await _loadFirst(emit);
    });
    on<CityPlacesQueryChanged>((event, emit) async {
      final query = event.query.trim();
      if (query == state.query && state.status.isSuccess) return;
      emit(state.copyWith(query: query));
      await _loadFirst(emit);
    });
    on<CityPlacesNextPageRequested>(_loadNext);
  }

  Future<void> _loadFirst(Emitter<CityPlacesState> emit) async {
    final generation = ++_generation;
    emit(state.copyWith(
      status: NetworkStatus.inProgress,
      places: const [],
      page: 0,
      loadingMore: false,
      loadMoreFailed: false,
    ));

    try {
      final page = await _repository.getPage(
        provinceId,
        category: state.category,
        query: state.query,
      );
      if (generation != _generation) return;
      emit(state.copyWith(
        status: NetworkStatus.success,
        places: page.places,
        page: page.currentPage,
        lastPage: page.lastPage,
        total: page.total,
        counts: page.counts.isEmpty ? state.counts : page.counts,
      ));
    } catch (_) {
      if (generation != _generation) return;
      emit(state.copyWith(status: NetworkStatus.failure));
    }
  }

  Future<void> _loadNext(
    CityPlacesNextPageRequested event,
    Emitter<CityPlacesState> emit,
  ) async {
    if (!state.status.isSuccess || state.loadingMore || !state.hasMore) {
      return;
    }
    final generation = _generation;
    emit(state.copyWith(loadingMore: true, loadMoreFailed: false));

    try {
      final page = await _repository.getPage(
        provinceId,
        category: state.category,
        query: state.query,
        page: state.page + 1,
      );
      if (generation != _generation) return;
      final seen = {for (final p in state.places) p.id};
      emit(state.copyWith(
        loadingMore: false,
        places: [
          ...state.places,
          ...page.places.where((p) => !seen.contains(p.id)),
        ],
        page: page.currentPage,
        lastPage: page.lastPage,
        total: page.total,
      ));
    } catch (_) {
      if (generation != _generation) return;
      emit(state.copyWith(loadingMore: false, loadMoreFailed: true));
    }
  }
}
