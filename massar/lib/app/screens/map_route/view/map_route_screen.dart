import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:massar/app/core/di.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/utils/external_maps.dart';
import 'package:massar/app/core/widget/curtain_slide_route.dart';
import 'package:massar/app/screens/map_route/bloc/map_route_bloc.dart';
import 'package:massar/app/screens/map_route/bloc/map_route_event.dart';
import 'package:massar/app/screens/map_route/bloc/map_route_state.dart';
import 'package:massar/app/screens/map_route/core/route_geometry.dart';
import 'package:massar/app/screens/map_route/widget/route_panel.dart';

/// A map centred on the place with its pin, the user's position and the
/// driving route between them. Open with [MapRouteScreen.open]; the place
/// must have a location ([Place.hasLocation]).
class MapRouteScreen extends StatelessWidget {
  final Place place;

  const MapRouteScreen({super.key, required this.place});

  static Future<void> open(BuildContext context, Place place) {
    return Navigator.of(context).push(
      CurtainSlideRoute(page: MapRouteScreen(place: place)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final destination = LatLng(place.latitude!, place.longitude!);
    return BlocProvider<MapRouteBloc>(
      create: (_) => locator<MapRouteBloc>(
        param1: destination,
        param2: context.s.code,
      )..add(const MapRouteRequested()),
      child: MapRouteView(place: place),
    );
  }
}

class MapRouteView extends StatefulWidget {
  final Place place;

  const MapRouteView({super.key, required this.place});

  @override
  State<MapRouteView> createState() => _MapRouteViewState();
}

class _MapRouteViewState extends State<MapRouteView>
    with WidgetsBindingObserver {
  static const _roadColor = Color(0xFFD4AF37);

  GoogleMapController? _controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  /// Back from the settings (location switched on, permission allowed):
  /// try again without making the user tap anything.
  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    if (lifecycle != AppLifecycleState.resumed) return;
    final bloc = context.read<MapRouteBloc>();
    final status = bloc.state.locationStatus;
    if (status == UserLocationStatus.serviceDisabled ||
        status == UserLocationStatus.deniedForever) {
      bloc.add(const MapRouteRequested());
    }
  }

  Future<void> _fitRoute(MapRouteState state) async {
    final controller = _controller;
    if (controller == null) return;

    final points = [
      state.destination,
      if (state.origin != null) state.origin!,
      ...?state.route?.points,
    ];

    try {
      if (points.length == 1) {
        await controller.animateCamera(
          CameraUpdate.newLatLngZoom(state.destination, 15),
        );
      } else {
        await controller.animateCamera(
          CameraUpdate.newLatLngBounds(RouteGeometry.bounds(points), 72),
        );
      }
    } catch (_) {
      // The map is not laid out yet; the next state change fits it again.
    }
  }

  Future<void> _openGoogleMaps(MapRouteState state) async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.s.couldNotOpenMaps;
    final opened = await ExternalMaps.open(
      ExternalMaps.directions(
        destination: state.destination,
        origin: state.origin,
      ),
    );
    if (!opened) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(failed)));
    }
  }

  Set<Polyline> _polylines(MapRouteState state) {
    final route = state.route;
    if (route == null || route.points.length < 2) return const {};
    final colors = context.appColors;

    return {
      if (!route.isStraightLine)
        // A wider, darker line underneath gives the route an outline that
        // reads on light and dark map tiles alike.
        Polyline(
          polylineId: const PolylineId('route-outline'),
          points: route.points,
          color: const Color(0xFF6B4E0C),
          width: 9,
          zIndex: 1,
        ),
      Polyline(
        polylineId: const PolylineId('route'),
        points: route.points,
        color: route.isStraightLine ? colors.accent : _roadColor,
        width: route.isStraightLine ? 4 : 6,
        zIndex: 2,
        patterns: route.isStraightLine
            ? [PatternItem.dash(24), PatternItem.gap(14)]
            : const [],
        startCap: Cap.roundCap,
        endCap: Cap.roundCap,
        jointType: JointType.round,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final s = context.s;

    return BlocConsumer<MapRouteBloc, MapRouteState>(
      listenWhen: (previous, current) =>
          previous.origin != current.origin || previous.route != current.route,
      listener: (context, state) => _fitRoute(state),
      builder: (context, state) {
        final bloc = context.read<MapRouteBloc>();

        return Scaffold(
          body: Stack(
            children: [
              GoogleMap(
                initialCameraPosition: CameraPosition(
                  target: state.destination,
                  zoom: 15,
                ),
                onMapCreated: (controller) {
                  _controller = controller;
                  _fitRoute(state);
                },
                markers: {
                  Marker(
                    markerId: const MarkerId('place'),
                    position: state.destination,
                    infoWindow: InfoWindow(
                        title: widget.place.nameFor(arabic: s.isArabic)),
                  ),
                },
                polylines: _polylines(state),
                // The blue dot needs the permission, so only once we have it.
                myLocationEnabled:
                    state.locationStatus == UserLocationStatus.found,
                myLocationButtonEnabled: false,
                zoomControlsEnabled: false,
                mapToolbarEnabled: false,
                compassEnabled: false,
                buildingsEnabled: false,
                // Room for the top bar and the bottom card.
                padding: EdgeInsets.only(top: 90.h, bottom: 230.h),
              ),
              SafeArea(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.xs,
                    AppSpacing.md,
                    0,
                  ),
                  child: _TopBar(title: s.routeTo(widget.place.nameFor(arabic: s.isArabic))),
                ),
              ),
              PositionedDirectional(
                start: AppSpacing.md,
                end: AppSpacing.md,
                bottom: 0,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: AppSpacing.md),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _RoundButton(
                          icon: Icons.zoom_out_map_rounded,
                          tooltip: s.showWholeRoute,
                          onPressed: () => _fitRoute(state),
                        ),
                        SizedBox(height: AppSpacing.sm),
                        RoutePanel(
                          state: state,
                          onRetry: () => bloc.add(const MapRouteRequested()),
                          onOpenSettings: () =>
                              bloc.add(const MapRouteSettingsRequested()),
                          onOpenGoogleMaps: () => _openGoogleMaps(state),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: colors.screen,
        );
      },
    );
  }
}

/// Back button and the title, on a card floating over the map.
class _TopBar extends StatelessWidget {
  final String title;

  const _TopBar({required this.title});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Container(
      padding: EdgeInsetsDirectional.only(end: AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(16.h),
        border: Border.all(color: colors.divider),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.maybePop(context),
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: colors.onCard,
              size: 20.h,
            ),
          ),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: colors.onCard,
                fontSize: 16.h,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Material(
      color: colors.card,
      shape: CircleBorder(side: BorderSide(color: colors.divider)),
      elevation: 3,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon, color: colors.onCard),
      ),
    );
  }
}
