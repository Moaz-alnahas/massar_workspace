import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/network/dio_service.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/screens/place_rating/bloc/place_rating_event.dart';
import 'package:massar/app/screens/place_rating/bloc/place_rating_state.dart';
import 'package:massar/app/screens/place_rating/core/place_rating_repository.dart';

/// The stars of one place: its average and count, and the signed-in user's
/// own rating. Saving is optimistic: the new average shows at once, the
/// server's numbers replace it when they arrive, and a failure puts the old
/// numbers back. `locator<PlaceRatingBloc>(param1: placeId)`.
class PlaceRatingBloc extends Bloc<PlaceRatingEvent, PlaceRatingState> {
  final PlaceRatingRepository _repository;
  final int placeId;

  PlaceRatingBloc({
    required PlaceRatingRepository repository,
    required this.placeId,
  })  : _repository = repository,
        super(const PlaceRatingState()) {
    on<PlaceRatingSynced>(_onSynced);
    on<PlaceRatingSubmitted>(_onSubmitted);
    on<PlaceRatingRemoved>(_onRemoved);
  }

  void _onSynced(PlaceRatingSynced event, Emitter<PlaceRatingState> emit) {
    if (state.isSaving) return;
    final place = event.place;
    emit(PlaceRatingState(
      average: place.rating,
      count: place.ratingsCount,
      myRating: place.myRating,
      myComment: place.myComment,
    ));
  }

  Future<void> _onSubmitted(
    PlaceRatingSubmitted event,
    Emitter<PlaceRatingState> emit,
  ) async {
    if (state.isSaving || event.stars < 1 || event.stars > 5) return;
    final before = state;

    // What the numbers will be once the server agrees.
    final total = before.average * before.count;
    final old = before.myRating;
    final count = old == null ? before.count + 1 : before.count;
    final average = count == 0
        ? 0.0
        : (total - (old ?? 0) + event.stars) / count;

    emit(before.copyWith(
      average: average,
      count: count,
      myRating: event.stars,
      myComment: event.comment,
      status: NetworkStatus.inProgress,
      lastAction: RatingAction.none,
    ));

    try {
      final saved =
          await _repository.save(placeId, event.stars, comment: event.comment);
      emit(PlaceRatingState(
        average: saved.average,
        count: saved.count,
        myRating: saved.myRating ?? event.stars,
        myComment: saved.myComment,
        status: NetworkStatus.success,
        lastAction: RatingAction.saved,
      ));
    } catch (e) {
      emit(before.copyWith(
        status: NetworkStatus.failure,
        lastAction: RatingAction.none,
        errorMessage: _message(e),
      ));
    }
  }

  Future<void> _onRemoved(
    PlaceRatingRemoved event,
    Emitter<PlaceRatingState> emit,
  ) async {
    final old = state.myRating;
    if (state.isSaving || old == null) return;
    final before = state;

    final count = before.count > 0 ? before.count - 1 : 0;
    final average =
        count == 0 ? 0.0 : (before.average * before.count - old) / count;

    emit(before.copyWith(
      average: average,
      count: count,
      clearMine: true,
      status: NetworkStatus.inProgress,
      lastAction: RatingAction.none,
    ));

    try {
      final saved = await _repository.remove(placeId);
      emit(PlaceRatingState(
        average: saved.average,
        count: saved.count,
        status: NetworkStatus.success,
        lastAction: RatingAction.removed,
      ));
    } catch (e) {
      emit(before.copyWith(
        status: NetworkStatus.failure,
        lastAction: RatingAction.none,
        errorMessage: _message(e),
      ));
    }
  }

  static String _message(Object e) => e is ApiException
      ? e.displayMessage
      : e.toString().replaceFirst('Exception: ', '');
}
