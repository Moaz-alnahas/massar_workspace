import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

/// Links that open Google Maps (the app when installed, else the browser).
abstract final class ExternalMaps {
  static String _at(LatLng p) => '${p.latitude},${p.longitude}';

  /// Turn-by-turn driving directions to [destination]; from [origin] when
  /// known, otherwise Google Maps starts from the phone's own position.
  static Uri directions({required LatLng destination, LatLng? origin}) =>
      Uri.https('www.google.com', '/maps/dir/', {
        'api': '1',
        if (origin != null) 'origin': _at(origin),
        'destination': _at(destination),
        'travelmode': 'driving',
      });

  /// A search, for places that have no location yet.
  static Uri search(String query) =>
      Uri.https('www.google.com', '/maps/search/', {
        'api': '1',
        'query': query,
      });

  /// Opens [uri] outside the app. False when nothing could open it.
  static Future<bool> open(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
