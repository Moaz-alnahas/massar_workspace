import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/utils/external_maps.dart';
import 'package:massar/app/screens/map_route/bloc/map_route_bloc.dart';
import 'package:massar/app/screens/map_route/bloc/map_route_event.dart';
import 'package:massar/app/screens/map_route/bloc/map_route_state.dart';
import 'package:massar/app/screens/map_route/core/directions_service.dart';
import 'package:massar/app/screens/map_route/core/location_service.dart';
import 'package:massar/app/screens/map_route/core/map_route_repository.dart';
import 'package:massar/app/screens/map_route/core/route_geometry.dart';

class _FakeLocation implements LocationService {
  Future<LatLng> Function() onPosition =
      () async => const LatLng(33.5138, 36.2765);
  int openedLocationSettings = 0;
  int openedAppSettings = 0;

  @override
  Future<LatLng> currentPosition() => onPosition();

  @override
  Future<bool> openAppSettings() async {
    openedAppSettings++;
    return true;
  }

  @override
  Future<bool> openLocationSettings() async {
    openedLocationSettings++;
    return true;
  }
}

class _FakeDirections extends DirectionsService {
  _FakeDirections() : super(apiKey: 'test');

  Future<RouteData> Function() onRoute = () async => const RouteData(
        points: [LatLng(33.5, 36.2), LatLng(33.6, 36.3), LatLng(33.7, 36.4)],
        distanceMeters: 12400,
        durationSeconds: 1260,
      );

  @override
  Future<RouteData> drivingRoute(LatLng from, LatLng to,
          {String languageCode = 'en'}) =>
      onRoute();
}

void main() {
  const destination = LatLng(33.7, 36.4);

  group('RouteGeometry', () {
    test('decodes Google\'s documented example polyline', () {
      final points = RouteGeometry.decodePolyline('_p~iF~ps|U_ulLnnqC_mqNvxq`@');
      expect(points.length, 3);
      expect(points[0].latitude, closeTo(38.5, 1e-6));
      expect(points[0].longitude, closeTo(-120.2, 1e-6));
      expect(points[1].latitude, closeTo(40.7, 1e-6));
      expect(points[1].longitude, closeTo(-120.95, 1e-6));
      expect(points[2].latitude, closeTo(43.252, 1e-6));
      expect(points[2].longitude, closeTo(-126.453, 1e-6));
    });

    test('distance between Damascus and Aleppo is about 310 km', () {
      final d = RouteGeometry.distanceMeters(
          const LatLng(33.5138, 36.2765), const LatLng(36.2021, 37.1343));
      expect(d, inInclusiveRange(300000, 320000));
    });
  });

  group('Place location', () {
    Place place(Object? lat, Object? lng) => Place.fromJson({
          'id': 1,
          'name': 'X',
          'type': 'landmark',
          'description': '',
          'latitude': lat,
          'longitude': lng,
        });

    test('numbers and numeric strings are read', () {
      expect(place(33.5, '36.2').hasLocation, isTrue);
      expect(place('33.5', 36.2).latitude, 33.5);
    });

    test('missing, partial, out of range or 0,0 is no location', () {
      expect(place(null, null).hasLocation, isFalse);
      expect(place(33.5, null).hasLocation, isFalse);
      expect(place(120, 36).hasLocation, isFalse);
      expect(place(0, 0).hasLocation, isFalse);
    });
  });

  test('Google Maps links carry origin, destination and driving mode', () {
    final uri = ExternalMaps.directions(
      origin: const LatLng(1.5, 2.5),
      destination: destination,
    );
    expect(uri.host, 'www.google.com');
    expect(uri.queryParameters['origin'], '1.5,2.5');
    expect(uri.queryParameters['destination'], '33.7,36.4');
    expect(uri.queryParameters['travelmode'], 'driving');
    expect(
      ExternalMaps.directions(destination: destination)
          .queryParameters
          .containsKey('origin'),
      isFalse,
    );
  });

  group('MapRouteBloc', () {
    late _FakeLocation location;
    late _FakeDirections directions;

    setUp(() {
      location = _FakeLocation();
      directions = _FakeDirections();
    });

    MapRouteBloc build({bool withKey = true}) => MapRouteBloc(
          destination: destination,
          locationService: location,
          repository:
              MapRouteRepository(service: withKey ? directions : null),
        );

    Future<MapRouteState> done(MapRouteBloc bloc) =>
        bloc.stream.firstWhere((s) => !s.isLoading);

    test('finds the user and draws the driving route', () async {
      final bloc = build();
      addTearDown(bloc.close);
      bloc.add(const MapRouteRequested());
      final state = await done(bloc);

      expect(state.locationStatus, UserLocationStatus.found);
      expect(state.origin, const LatLng(33.5138, 36.2765));
      expect(state.route!.isStraightLine, isFalse);
      expect(state.route!.points.length, 3);
      expect(state.route!.distanceMeters, 12400);
      expect(state.route!.durationSeconds, 1260);
    });

    test('without an API key a straight line is drawn', () async {
      final bloc = build(withKey: false);
      addTearDown(bloc.close);
      bloc.add(const MapRouteRequested());
      final state = await done(bloc);

      expect(state.route!.isStraightLine, isTrue);
      expect(state.route!.points, [const LatLng(33.5138, 36.2765), destination]);
      expect(state.route!.distanceMeters, greaterThan(0));
    });

    test('a failed directions request falls back to a straight line',
        () async {
      directions.onRoute = () async => throw Exception('REQUEST_DENIED');
      final bloc = build();
      addTearDown(bloc.close);
      bloc.add(const MapRouteRequested());

      expect((await done(bloc)).route!.isStraightLine, isTrue);
    });

    for (final (failure, status) in [
      (LocationFailure.serviceDisabled, UserLocationStatus.serviceDisabled),
      (LocationFailure.denied, UserLocationStatus.denied),
      (LocationFailure.deniedForever, UserLocationStatus.deniedForever),
      (LocationFailure.unavailable, UserLocationStatus.unavailable),
    ]) {
      test('$failure is shown as $status, with no route', () async {
        location.onPosition = () async => throw LocationException(failure);
        final bloc = build();
        addTearDown(bloc.close);
        bloc.add(const MapRouteRequested());
        final state = await done(bloc);

        expect(state.locationStatus, status);
        expect(state.route, isNull);
      });
    }

    test('settings: location settings when off, app settings when blocked',
        () async {
      location.onPosition =
          () async => throw const LocationException(LocationFailure.serviceDisabled);
      final bloc = build();
      addTearDown(bloc.close);
      bloc.add(const MapRouteRequested());
      await done(bloc);
      bloc.add(const MapRouteSettingsRequested());
      await Future<void>.delayed(Duration.zero);
      expect(location.openedLocationSettings, 1);

      location.onPosition =
          () async => throw const LocationException(LocationFailure.deniedForever);
      bloc.add(const MapRouteRequested());
      await done(bloc);
      bloc.add(const MapRouteSettingsRequested());
      await Future<void>.delayed(Duration.zero);
      expect(location.openedAppSettings, 1);
    });

    test('allowing location after a refusal then shows the route', () async {
      location.onPosition =
          () async => throw const LocationException(LocationFailure.denied);
      final bloc = build();
      addTearDown(bloc.close);
      bloc.add(const MapRouteRequested());
      expect((await done(bloc)).locationStatus, UserLocationStatus.denied);

      location.onPosition = () async => const LatLng(33.5, 36.2);
      bloc.add(const MapRouteRequested());
      final state = await bloc.stream
          .firstWhere((s) => s.route != null && !s.isLoading);
      expect(state.locationStatus, UserLocationStatus.found);
    });
  });
}
