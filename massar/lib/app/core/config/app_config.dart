import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Build-time settings. No key lives in git.
///
/// The Google Maps key is read, in order, from:
/// 1. `--dart-define=GOOGLE_MAPS_API_KEY=...` (optional override), then
/// 2. the key the map itself uses: `MAPS_API_KEY` in `android/local.properties`
///    (Android) or `ios/Flutter/Keys.xcconfig` (iOS), handed over by the
///    native side at start-up. So a normal `flutter run` needs no flag.
abstract final class AppConfig {
  /// "Continue with Google": the OAuth *Web* client ID from Google Cloud
  /// Console (APIs & Services > Credentials), the same value as
  /// GOOGLE_CLIENT_ID on the server. Not a secret. Paste it here, or pass
  /// `--dart-define=GOOGLE_WEB_CLIENT_ID=...`. While empty, the Google
  /// button says sign-in is not set up yet.
  static const googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
    defaultValue:
        '641717582206-gff1hv33uu6r17an3chu3suhcanftj93.apps.googleusercontent.com',
  );

  /// Cities, places and offers come from the data file in the app
  /// (`assets/data/massar_data.json`) instead of the server. Build with
  /// `--dart-define=BUNDLED_CATALOG=false` to read them from the server.
  static const useBundledCatalog =
      bool.fromEnvironment('BUNDLED_CATALOG', defaultValue: true);

  static bool get hasGoogleSignIn => googleWebClientId.trim().isNotEmpty;

  static const _definedMapsKey = String.fromEnvironment('GOOGLE_MAPS_API_KEY');
  static const _channel = MethodChannel('massar/app_config');

  static String _mapsKey = _definedMapsKey.trim();
  static Map<String, String> _mapsHeaders = const {};

  /// Key for the driving route (Routes API, or the older Directions API).
  /// Empty when none is configured: the map then draws a straight line and
  /// offers to open Google Maps instead.
  static String get googleMapsApiKey => _mapsKey;

  static bool get hasGoogleMapsApiKey => _mapsKey.isNotEmpty;

  /// Headers that let Google accept a key restricted to this Android / iOS
  /// app (X-Android-Package + X-Android-Cert, or X-Ios-Bundle-Identifier).
  static Map<String, String> get googleMapsRequestHeaders => _mapsHeaders;

  /// Reads the native side's key once, before the app starts. Never throws.
  static Future<void> load() async {
    if (kIsWeb) return;
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>('mapsConfig');
      if (result == null) return;
      final nativeKey = (result['apiKey'] as String? ?? '').trim();
      if (_mapsKey.isEmpty) _mapsKey = nativeKey;

      final headers = <String, String>{};
      final package = (result['androidPackage'] as String? ?? '').trim();
      final cert = (result['androidCert'] as String? ?? '').trim();
      final bundle = (result['iosBundleId'] as String? ?? '').trim();
      if (package.isNotEmpty && cert.isNotEmpty) {
        headers['X-Android-Package'] = package;
        headers['X-Android-Cert'] = cert;
      }
      if (bundle.isNotEmpty) headers['X-Ios-Bundle-Identifier'] = bundle;
      _mapsHeaders = headers;
    } catch (_) {
      // No native side (tests, desktop): only the dart-define key, if any.
    }
  }
}
