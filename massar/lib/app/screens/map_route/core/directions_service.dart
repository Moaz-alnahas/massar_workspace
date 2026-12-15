import 'package:dio/dio.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:massar/app/screens/map_route/core/route_geometry.dart';

/// A driving route as Google returns it.
class RouteData {
  final List<LatLng> points;
  final int? distanceMeters;
  final int? durationSeconds;

  const RouteData({
    required this.points,
    this.distanceMeters,
    this.durationSeconds,
  });
}

/// Asks Google for the driving route between two points.
///
/// Tries the Routes API first (`routes.googleapis.com`, what new Google Cloud
/// projects can enable) and falls back to the older Directions API
/// (`maps.googleapis.com/maps/api/directions`) for keys that only have that
/// one. Throws when neither answers with a route.
///
/// Uses its own [Dio] (not the app's), so the Massar API's base URL, token
/// and error handling never touch Google's requests.
class DirectionsService {
  final Dio _dio;
  final String apiKey;

  /// Lets Google accept a key restricted to this app (see AppConfig).
  final Map<String, String> appHeaders;

  DirectionsService({required this.apiKey, this.appHeaders = const {}, Dio? dio})
      : _dio = dio ??
            Dio(BaseOptions(
              connectTimeout: const Duration(seconds: 12),
              receiveTimeout: const Duration(seconds: 12),
            ));

  Future<RouteData> drivingRoute(
    LatLng from,
    LatLng to, {
    String languageCode = 'en',
  }) async {
    try {
      return await _routesApi(from, to, languageCode);
    } catch (_) {
      return _directionsApi(from, to, languageCode);
    }
  }

  Future<RouteData> _routesApi(LatLng from, LatLng to, String language) async {
    Map<String, dynamic> point(LatLng p) => {
          'location': {
            'latLng': {'latitude': p.latitude, 'longitude': p.longitude},
          },
        };

    final response = await _dio.post(
      'https://routes.googleapis.com/directions/v2:computeRoutes',
      data: {
        'origin': point(from),
        'destination': point(to),
        'travelMode': 'DRIVE',
        'routingPreference': 'TRAFFIC_UNAWARE',
        'languageCode': language,
        'units': 'METRIC',
      },
      options: Options(headers: {
        'Content-Type': 'application/json',
        'X-Goog-Api-Key': apiKey,
        ...appHeaders,
        'X-Goog-FieldMask':
            'routes.distanceMeters,routes.duration,routes.polyline.encodedPolyline',
      }),
    );

    final data = response.data;
    final routes = data is Map ? data['routes'] : null;
    if (routes is! List || routes.isEmpty || routes.first is! Map) {
      throw const FormatException('No route');
    }
    final route = Map<String, dynamic>.from(routes.first as Map);
    final encoded = (route['polyline'] as Map?)?['encodedPolyline'];
    if (encoded is! String || encoded.isEmpty) {
      throw const FormatException('No polyline');
    }

    // duration comes as "1234s"
    final duration = int.tryParse(
      (route['duration'] ?? '').toString().replaceAll(RegExp(r'[^0-9]'), ''),
    );

    return RouteData(
      points: RouteGeometry.decodePolyline(encoded),
      distanceMeters: (route['distanceMeters'] as num?)?.toInt(),
      durationSeconds: duration,
    );
  }

  Future<RouteData> _directionsApi(
      LatLng from, LatLng to, String language) async {
    String at(LatLng p) => '${p.latitude},${p.longitude}';

    final response = await _dio.get(
      'https://maps.googleapis.com/maps/api/directions/json',
      queryParameters: {
        'origin': at(from),
        'destination': at(to),
        'mode': 'driving',
        'language': language,
        'key': apiKey,
      },
    );

    final data = response.data;
    if (data is! Map || data['status'] != 'OK') {
      throw FormatException('Directions: ${data is Map ? data['status'] : '?'}');
    }
    final routes = data['routes'];
    if (routes is! List || routes.isEmpty) {
      throw const FormatException('No route');
    }
    final route = Map<String, dynamic>.from(routes.first as Map);
    final encoded = (route['overview_polyline'] as Map?)?['points'];
    if (encoded is! String || encoded.isEmpty) {
      throw const FormatException('No polyline');
    }

    int? distance;
    int? duration;
    final legs = route['legs'];
    if (legs is List && legs.isNotEmpty && legs.first is Map) {
      final leg = legs.first as Map;
      distance = ((leg['distance'] as Map?)?['value'] as num?)?.toInt();
      duration = ((leg['duration'] as Map?)?['value'] as num?)?.toInt();
    }

    return RouteData(
      points: RouteGeometry.decodePolyline(encoded),
      distanceMeters: distance,
      durationSeconds: duration,
    );
  }
}
