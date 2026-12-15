import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/network/dio_service.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/screens/place_details/bloc/place_details_event.dart';
import 'package:massar/app/screens/place_details/bloc/place_details_state.dart';
import 'package:massar/app/screens/place_details/core/place_details_repository.dart';

/// Loads one place (with its offers) for the details screen.
class PlaceDetailsBloc extends Bloc<PlaceDetailsEvent, PlaceDetailsState> {
  final PlaceDetailsRepository repository;
  final int placeId;

  PlaceDetailsBloc({required this.repository, required this.placeId})
      : super(const PlaceDetailsState()) {
    on<PlaceDetailsRequested>(_onRequested);
  }

  Future<void> _onRequested(
    PlaceDetailsRequested event,
    Emitter<PlaceDetailsState> emit,
  ) async {
    emit(state.copyWith(status: NetworkStatus.inProgress, notFound: false));

    try {
      final place = await repository.getPlace(placeId);
      if (place == null) {
        emit(state.copyWith(status: NetworkStatus.failure, notFound: true));
        return;
      }
      emit(state.copyWith(status: NetworkStatus.success, place: place));
    } on ApiException catch (e) {
      emit(state.copyWith(
        status: NetworkStatus.failure,
        notFound: e.statusCode == 404,
        errorMessage: e.displayMessage,
      ));
    } catch (e) {
      emit(state.copyWith(
        status: NetworkStatus.failure,
        errorMessage: e.toString(),
      ));
    }
  }
}
