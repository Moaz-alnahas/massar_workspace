import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:massar/app/core/widget/helper_text.dart';

/// The Map tab. Places have no coordinates in the API yet, so the map shows
/// Syria and a short note; markers come once places get a location.
class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  static const _syria = CameraPosition(
    target: LatLng(34.8149145, 39.0464523),
    zoom: 6,
  );

  GoogleMapController? _controller;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Scaffold(
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: FloatingActionButton(
        tooltip: context.s.navMap,
        onPressed: () => _controller?.animateCamera(
          CameraUpdate.newCameraPosition(_syria),
        ),
        backgroundColor: colors.button,
        child: Icon(Icons.center_focus_strong_rounded, color: colors.onButton),
      ),
      body: Stack(
        children: [
          GoogleMap(
            onMapCreated: (controller) => _controller = controller,
            zoomControlsEnabled: false,
            mapType: MapType.normal,
            buildingsEnabled: false,
            indoorViewEnabled: false,
            trafficEnabled: false,
            mapToolbarEnabled: false,
            compassEnabled: false,
            initialCameraPosition: _syria,
          ),
          SafeArea(
            child: Padding(
              padding: AppSpacing.screen,
              child: Container(
                padding: AppSpacing.card,
                decoration: BoxDecoration(
                  color: colors.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colors.divider),
                ),
                child: HelperText(context.s.mapHelp),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
