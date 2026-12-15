import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:massar/app/core/utils/app_logger.dart';
import 'package:massar/app/screens/map_route/core/directions_service.dart';
import 'package:massar/app/screens/map_route/core/route_geometry.dart';

/// The line to draw from the user to the place.
class MapRoute {
  final List<LatLng> points;
  final int? distanceMeters;
  final int? durationSeconds;

  /// True when Google gave no driving route (no API key, no internet, the
  /// API is not enabled): [points] is then just the two ends.
  final bool isStraightLine;

  const MapRoute({
    required this.points,
    required this.isStraightLine,
    this.distanceMeters,
    this.durationSeconds,
  });
}

class MapRouteRepository {
  /// Null when no Google key was given at build time.
  final DirectionsService? service;

  MapRouteRepository({this.service});

  /// The driving route, or a straight line when it cannot be had. Never
  /// throws: the map always has something to draw.
  Future<MapRoute> route(
    LatLng from,
    LatLng to, {
    String languageCode = 'en',
  }) async {
    final directions = service;
    if (directions != null) {
      try {
        final road = await directions.drivingRoute(from, to,
            languageCode: languageCode);
        if (road.points.length >= 2) {
          return MapRoute(
            points: road.points,
            isStraightLine: false,
            distanceMeters: road.distanceMeters,
            durationSeconds: road.durationSeconds,
          );
        }
      } catch (e) {
        appLog('Driving route unavailable, drawing a straight line: $e');
      }
    }

    return MapRoute(
      points: [from, to],
      isStraightLine: true,
      distanceMeters: RouteGeometry.distanceMeters(from, to).round(),
    );
  }
}
