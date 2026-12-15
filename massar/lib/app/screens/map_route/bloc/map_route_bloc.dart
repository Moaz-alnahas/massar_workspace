import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:massar/app/screens/map_route/bloc/map_route_event.dart';
import 'package:massar/app/screens/map_route/bloc/map_route_state.dart';
import 'package:massar/app/screens/map_route/core/location_service.dart';
import 'package:massar/app/screens/map_route/core/map_route_repository.dart';

/// The route screen: where the user is (with every permission case) and the
/// line from there to the place. One bloc per opened place:
/// `locator<MapRouteBloc>(param1: destination, param2: languageCode)`.
class MapRouteBloc extends Bloc<MapRouteEvent, MapRouteState> {
  final LocationService _location;
  final MapRouteRepository _repository;
  final String languageCode;

  MapRouteBloc({
    required LatLng destination,
    required LocationService locationService,
    required MapRouteRepository repository,
    this.languageCode = 'en',
  })  : _location = locationService,
        _repository = repository,
        super(MapRouteState(destination: destination)) {
    on<MapRouteRequested>(_onRequested);
    on<MapRouteSettingsRequested>(_onSettingsRequested);
  }

  /// A second "Try again" while the first is still running is ignored.
  bool _busy = false;

  Future<void> _onRequested(
    MapRouteRequested event,
    Emitter<MapRouteState> emit,
  ) async {
    if (_busy) return;
    _busy = true;
    try {
      await _locateAndRoute(emit);
    } finally {
      _busy = false;
    }
  }

  Future<void> _locateAndRoute(Emitter<MapRouteState> emit) async {
    emit(state.copyWith(locationStatus: UserLocationStatus.locating));

    final LatLng origin;
    try {
      origin = await _location.currentPosition();
    } on LocationException catch (e) {
      emit(state.copyWith(locationStatus: _statusFor(e.failure)));
      return;
    } catch (_) {
      emit(state.copyWith(locationStatus: UserLocationStatus.unavailable));
      return;
    }

    emit(state.copyWith(
      locationStatus: UserLocationStatus.found,
      origin: origin,
      loadingRoute: true,
    ));

    final route = await _repository.route(
      origin,
      state.destination,
      languageCode: languageCode,
    );

    emit(state.copyWith(route: route, loadingRoute: false));
  }

  Future<void> _onSettingsRequested(
    MapRouteSettingsRequested event,
    Emitter<MapRouteState> emit,
  ) async {
    try {
      if (state.locationStatus == UserLocationStatus.serviceDisabled) {
        await _location.openLocationSettings();
      } else {
        await _location.openAppSettings();
      }
    } catch (_) {
      // Nothing to open on this platform; the banner stays as it is.
    }
  }

  static UserLocationStatus _statusFor(LocationFailure failure) =>
      switch (failure) {
        LocationFailure.serviceDisabled => UserLocationStatus.serviceDisabled,
        LocationFailure.denied => UserLocationStatus.denied,
        LocationFailure.deniedForever => UserLocationStatus.deniedForever,
        LocationFailure.unavailable => UserLocationStatus.unavailable,
      };
}
