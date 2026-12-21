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

  /// The heart changes at once, on every tap. The saving happens behind it,
  /// one request at a time per place; taps made meanwhile are sent after it.
  Future<void> _onToggled(
    FavoriteToggled event,
    Emitter<FavoritesState> emit,
  ) async {
    final place = event.place;
    final id = place.id;
    final wasFavorite = state.isFavorite(place);
    final oldIndex = state.places.indexWhere((p) => p.id == id);
    final saving = state.pending.contains(id);

    place.isFavorite = !wasFavorite;
    final others = state.places.where((p) => p.id != id);
    emit(
      state.copyWith(
        known: {...state.known, id: !wasFavorite},
        places: wasFavorite ? others.toList() : [place, ...others],
        pending: {...state.pending, id},
      ),
    );
    if (saving) return; // the handler already saving this place sends it

    var saved = wasFavorite;
    try {
      // Not pending any more: the user logged out meanwhile.
      while (state.pending.contains(id) && state.known[id] != saved) {
        final wanted = !saved;
        wanted ? await repository.add(id) : await repository.remove(id);
        saved = wanted;
      }
      emit(state.copyWith(pending: {...state.pending}..remove(id)));
    } catch (e) {
      if (!state.pending.contains(id)) return;
      // Put it back to what is really saved and tell the user.
      place.isFavorite = saved;
      final places = state.places.where((p) => p.id != id).toList();
      if (saved) {
        places.insert(oldIndex < 0 ? 0 : oldIndex.clamp(0, places.length), place);
      }
      emit(
        state.copyWith(
          known: {...state.known, id: saved},
          places: places,
          pending: {...state.pending}..remove(id),
          toggleError: e is ApiException ? e.displayMessage : e.toString(),
          toggleErrorCount: state.toggleErrorCount + 1,
        ),
      );
    }
  }
}
