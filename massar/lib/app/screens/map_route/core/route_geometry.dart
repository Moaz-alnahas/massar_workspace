import 'dart:math' as math;

import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Pure helpers for the route on the map (no plugins, so they are testable).
abstract final class RouteGeometry {
  /// Decodes a Google "encoded polyline" (what the Routes and Directions
  /// APIs return) into points.
  static List<LatLng> decodePolyline(String encoded) {
    final points = <LatLng>[];
    var index = 0;
    var lat = 0;
    var lng = 0;

    int next() {
      var result = 0;
      var shift = 0;
      int b;
      do {
        if (index >= encoded.length) throw const FormatException('Bad polyline');
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      return (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
    }

    while (index < encoded.length) {
      lat += next();
      lng += next();
      points.add(LatLng(lat / 1e5, lng / 1e5));
    }
    return points;
  }

  /// Distance in metres between two points along the earth's surface.
  static double distanceMeters(LatLng a, LatLng b) {
    const earthRadius = 6371000.0;
    double rad(double deg) => deg * math.pi / 180;
    final dLat = rad(b.latitude - a.latitude);
    final dLng = rad(b.longitude - a.longitude);
    final h = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(rad(a.latitude)) *
            math.cos(rad(b.latitude)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    return 2 * earthRadius * math.asin(math.min(1, math.sqrt(h)));
  }

  /// The smallest box holding every point (at least two points needed for a
  /// box the map can zoom to; a single point gets a small box around it).
  static LatLngBounds bounds(List<LatLng> points) {
    var south = points.first.latitude;
    var north = south;
    var west = points.first.longitude;
    var east = west;
    for (final p in points) {
      south = math.min(south, p.latitude);
      north = math.max(north, p.latitude);
      west = math.min(west, p.longitude);
      east = math.max(east, p.longitude);
    }
    if (north - south < 0.002) {
      south -= 0.001;
      north += 0.001;
    }
    if (east - west < 0.002) {
      west -= 0.001;
      east += 0.001;
    }
    return LatLngBounds(
      southwest: LatLng(south, west),
      northeast: LatLng(north, east),
    );
  }
}
