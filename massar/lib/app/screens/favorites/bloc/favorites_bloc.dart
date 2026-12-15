import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/network/dio_service.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/screens/favorites/bloc/favorites_event.dart';
import 'package:massar/app/screens/favorites/bloc/favorites_state.dart';
import 'package:massar/app/screens/favorites/core/favorites_repository.dart';

/// One app-wide list of the user's favorites. Every heart button and the
/// Favorites tab read it, so a tap anywhere shows everywhere at once.
class FavoritesBloc extends Bloc<FavoritesEvent, FavoritesState> {
  final FavoritesRepository repository;

  FavoritesBloc({required this.repository}) : super(const FavoritesState()) {
    on<FavoritesRequested>(_onRequested);
    on<FavoriteToggled>(_onToggled);
    on<FavoritesCleared>((_, emit) => emit(const FavoritesState()));
  }

  Future<void> _onRequested(
    FavoritesRequested event,
    Emitter<FavoritesState> emit,
  ) async {
    emit(state.copyWith(status: NetworkStatus.inProgress));

    try {
      final places = await repository.getFavorites();

      // Taps still on their way keep the value the user just chose.
      final known = <int, bool>{
        for (final entry in state.known.entries)
          if (state.pending.contains(entry.key)) entry.key: entry.value,
      };
      final ids = places.map((p) => p.id).toSet();
      for (final id in ids) {
        known.putIfAbsent(id, () => true);
      }
      // Loaded: anything we saw before that is not in the list is not a
      // favorite (e.g. removed on another phone).
      for (final id in state.known.keys) {
        known.putIfAbsent(id, () => false);
      }

      emit(
        state.copyWith(
          status: NetworkStatus.success,
          places: places.where((p) => known[p.id] != false).toList(),
          known: known,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: NetworkStatus.failure,
          errorMessage: e is ApiException ? e.displayMessage : e.toString(),
        ),
      );
    }
  }

  Future<void> _onToggled(
    FavoriteToggled event,
    Emitter<FavoritesState> emit,
  ) async {
    final place = event.place;
    if (state.pending.contains(place.id)) return;

    final wasFavorite = state.isFavorite(place);
    final oldIndex = state.places.indexWhere((p) => p.id == place.id);

    // Show the new state right away, like Instagram.
    place.isFavorite = !wasFavorite;
    emit(
      state.copyWith(
        known: {...state.known, place.id: !wasFavorite},
        places: wasFavorite
            ? state.places.where((p) => p.id != place.id).toList()
            : [place, ...state.places.where((p) => p.id != place.id)],
        pending: {...state.pending, place.id},
      ),
    );

    try {
      if (wasFavorite) {
        await repository.remove(place.id);
      } else {
        await repository.add(place.id);
      }
      emit(state.copyWith(pending: {...state.pending}..remove(place.id)));
    } catch (e) {
      // Put it back the way it was and tell the user.
      place.isFavorite = wasFavorite;
      final places = state.places.where((p) => p.id != place.id).toList();
      if (wasFavorite) {
        places.insert(
          oldIndex < 0 ? 0 : oldIndex.clamp(0, places.length),
          place,
        );
      }
      emit(
        state.copyWith(
          known: {...state.known, place.id: wasFavorite},
          places: places,
          pending: {...state.pending}..remove(place.id),
          toggleError: e is ApiException ? e.displayMessage : e.toString(),
          toggleErrorCount: state.toggleErrorCount + 1,
        ),
      );
    }
  }
}
