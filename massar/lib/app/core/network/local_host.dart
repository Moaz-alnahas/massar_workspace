import 'package:flutter/foundation.dart';

/// The API address given at build time:
///
///   flutter build appbundle --release --dart-define=API_BASE_URL=https://api.example.com
///
/// Release builds must have one (and it must be HTTPS: Android blocks plain
/// http in a released app).
const String _configuredBaseUrl = String.fromEnvironment('API_BASE_URL');

/// While developing: the computer running `php artisan serve` on the same
/// Wi-Fi as the phone (change the IP to yours, or pass API_BASE_URL).
const String _developmentBaseUrl = 'http://192.168.1.7:8000';

String getBaseUrl() {
  if (_configuredBaseUrl.isNotEmpty) {
    final url = _configuredBaseUrl.endsWith('/')
        ? _configuredBaseUrl.substring(0, _configuredBaseUrl.length - 1)
        : _configuredBaseUrl;

    if (!kDebugMode && !url.startsWith('https://')) {
      throw StateError(
          'API_BASE_URL must start with https:// in a release build (got "$url").');
    }
    return url;
  }

  if (kDebugMode) return _developmentBaseUrl;

  throw StateError(
    'API_BASE_URL is not set. Build the release with '
    '--dart-define=API_BASE_URL=https://your-api-address',
  );
}

/// The full address of an image the API gave us. Uploaded images come as
/// relative `/storage/...` paths; Google/Facebook avatars are full URLs.
String imageUrl(String path) =>
    path.startsWith('http') ? path : '${getBaseUrl()}$path';
