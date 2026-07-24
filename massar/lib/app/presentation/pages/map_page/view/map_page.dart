import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:massar/app/core/resource/color_manager.dart';

class MapPage extends StatelessWidget {
  const MapPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // context.read<MapScreenBloc>().add(GoToMyLocation());
        },
        backgroundColor: ColorManager.black,
        child: Icon(
          Icons.map_rounded,
          color: ColorManager.white,
        ),
      ),
      body: GoogleMap(
        onMapCreated: (controller) {
          // context
          //     .read<MapScreenBloc>()
          //     .add(SetMapControllerEvent(Completer()..complete(controller)));
        },
        zoomControlsEnabled: false,
        mapType: MapType.normal,
        buildingsEnabled: false,
        indoorViewEnabled: false,
        trafficEnabled: false,
        mapToolbarEnabled: false,
        compassEnabled: false,
        liteModeEnabled: false,
        // markers: state.markers,
        initialCameraPosition: const CameraPosition(
          target: LatLng(34.8149145, 39.0464523),
          zoom: 6,
        ),
      ),
    );
  }
}
