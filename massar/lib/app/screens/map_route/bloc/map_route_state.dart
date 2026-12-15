import 'package:equatable/equatable.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:massar/app/screens/map_route/core/map_route_repository.dart';

enum UserLocationStatus {
  /// Asking for permission / waiting for a GPS fix.
  locating,
  found,
  serviceDisabled,
  denied,
  deniedForever,
  unavailable;

  bool get isProblem =>
      this != UserLocationStatus.locating && this != UserLocationStatus.found;
}

class MapRouteState extends Equatable {
  /// The place.
  final LatLng destination;
  final UserLocationStatus locationStatus;

  /// The user, once found.
  final LatLng? origin;

  /// The line to draw, once computed (road or straight).
  final MapRoute? route;

  /// True while Google is asked for the driving route.
  final bool loadingRoute;

  const MapRouteState({
    required this.destination,
    this.locationStatus = UserLocationStatus.locating,
    this.origin,
    this.route,
    this.loadingRoute = false,
  });

  bool get isLoading =>
      locationStatus == UserLocationStatus.locating || loadingRoute;

  MapRouteState copyWith({
    UserLocationStatus? locationStatus,
    LatLng? origin,
    MapRoute? route,
    bool? loadingRoute,
    bool clearRoute = false,
  }) =>
      MapRouteState(
        destination: destination,
        locationStatus: locationStatus ?? this.locationStatus,
        origin: origin ?? this.origin,
        route: clearRoute ? null : (route ?? this.route),
        loadingRoute: loadingRoute ?? this.loadingRoute,
      );

  @override
  List<Object?> get props =>
      [destination, locationStatus, origin, route, loadingRoute];
}
