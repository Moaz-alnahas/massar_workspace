import 'package:equatable/equatable.dart';

abstract class MapRouteEvent extends Equatable {
  const MapRouteEvent();

  @override
  List<Object?> get props => [];
}

/// Finds the user (asking for permission if needed) and draws the route.
/// Also used for "Try again" / "Allow location", and when the user comes
/// back from the settings.
class MapRouteRequested extends MapRouteEvent {
  const MapRouteRequested();
}

/// Opens the settings page that fixes the current problem: the phone's
/// location settings when location is off, the app's page when the
/// permission was denied for good.
class MapRouteSettingsRequested extends MapRouteEvent {
  const MapRouteSettingsRequested();
}
