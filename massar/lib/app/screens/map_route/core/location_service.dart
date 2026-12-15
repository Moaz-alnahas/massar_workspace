import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Why the user's position could not be read.
enum LocationFailure {
  /// The phone's location (GPS) is switched off.
  serviceDisabled,

  /// The user said no; asking again is still possible.
  denied,

  /// The user said "never ask again" (or a policy blocks it): only the app
  /// settings can change it.
  deniedForever,

  /// Permission is fine but no position came (no signal, timeout).
  unavailable,
}

class LocationException implements Exception {
  final LocationFailure failure;
  const LocationException(this.failure);

  @override
  String toString() => 'LocationException($failure)';
}

/// The user's position, with the whole permission dance. An interface so
/// the map's bloc can be tested without a phone.
abstract class LocationService {
  /// Asks for permission when needed, then returns where the user is.
  /// Throws [LocationException].
  Future<LatLng> currentPosition();

  /// The phone's location settings (to switch location on).
  Future<bool> openLocationSettings();

  /// This app's settings page (to allow a permission denied for good).
  Future<bool> openAppSettings();
}

class GeolocatorLocationService implements LocationService {
  static const _timeLimit = Duration(seconds: 15);

  @override
  Future<LatLng> currentPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LocationException(LocationFailure.serviceDisabled);
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.unableToDetermine) {
      permission = await Geolocator.requestPermission();
    }
    switch (permission) {
      case LocationPermission.denied:
      case LocationPermission.unableToDetermine:
        throw const LocationException(LocationFailure.denied);
      case LocationPermission.deniedForever:
        throw const LocationException(LocationFailure.deniedForever);
      case LocationPermission.whileInUse:
      case LocationPermission.always:
        break;
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: _timeLimit,
        ),
      );
      return LatLng(position.latitude, position.longitude);
    } on LocationServiceDisabledException {
      throw const LocationException(LocationFailure.serviceDisabled);
    } on PermissionDeniedException {
      throw const LocationException(LocationFailure.denied);
    } catch (_) {
      // Timed out or no fix: the last known position is better than nothing.
      final last = await _lastKnown();
      if (last != null) return last;
      throw const LocationException(LocationFailure.unavailable);
    }
  }

  Future<LatLng?> _lastKnown() async {
    try {
      final last = await Geolocator.getLastKnownPosition();
      return last == null ? null : LatLng(last.latitude, last.longitude);
    } catch (_) {
      return null; // not supported on this platform
    }
  }

  @override
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  @override
  Future<bool> openAppSettings() => Geolocator.openAppSettings();
}
