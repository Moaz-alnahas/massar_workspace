import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/widget/curtain_slide_route.dart';
import 'package:massar/app/screens/place_details/view/place_details_screen.dart';

/// A city's places on the map. Tap a pin for its name, and the name to open
/// the place.
class PlacesMapScreen extends StatelessWidget {
  final String title;
  final List<Place> places;

  const PlacesMapScreen({super.key, required this.title, required this.places});

  static Future<void> open(
    BuildContext context, {
    required String title,
    required List<Place> places,
  }) =>
      Navigator.of(context).push(
        CurtainSlideRoute(page: PlacesMapScreen(title: title, places: places)),
      );

  /// The smallest box around [places]; null when none has a location.
  static LatLngBounds? boundsOf(List<Place> places) {
    final located = places.where((p) => p.hasLocation).toList();
    if (located.isEmpty) return null;
    final lats = located.map((p) => p.latitude!).toList()..sort();
    final lngs = located.map((p) => p.longitude!).toList()..sort();
    return LatLngBounds(
      southwest: LatLng(lats.first, lngs.first),
      northeast: LatLng(lats.last, lngs.last),
    );
  }

  @override
  Widget build(BuildContext context) {
    final arabic = context.s.isArabic;
    final bounds = boundsOf(places);

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: GoogleMap(
        initialCameraPosition: CameraPosition(
          target: bounds == null
              ? const LatLng(34.8149145, 39.0464523)
              : LatLng(
                  (bounds.southwest.latitude + bounds.northeast.latitude) / 2,
                  (bounds.southwest.longitude + bounds.northeast.longitude) / 2,
                ),
          zoom: bounds == null ? 6 : 10,
        ),
        onMapCreated: (controller) {
          // One spot has no box to fit: the starting zoom is right for it.
          if (bounds != null && bounds.southwest != bounds.northeast) {
            controller.moveCamera(CameraUpdate.newLatLngBounds(bounds, 60));
          }
        },
        mapToolbarEnabled: false,
        zoomControlsEnabled: false,
        markers: {
          for (final place in places)
            if (place.hasLocation)
              Marker(
                markerId: MarkerId('${place.id}'),
                position: LatLng(place.latitude!, place.longitude!),
                // The closest pin hue to the app's gold.
                icon: BitmapDescriptor.defaultMarkerWithHue(45),
                infoWindow: InfoWindow(
                  title: place.nameFor(arabic: arabic),
                  onTap: () => PlaceDetailsScreen.open(
                    context,
                    placeId: place.id,
                    preview: place,
                  ),
                ),
              ),
        },
      ),
    );
  }
}
