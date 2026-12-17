import 'package:flutter/foundation.dart';

/// An API address given at build time overrides the default:
///
///   flutter build appbundle --release --dart-define=API_BASE_URL=https://api.example.com
///
/// It must be HTTPS in a release build (Android blocks plain http in a
/// released app). Without it, release builds use the hosted server below.
const String _configuredBaseUrl = String.fromEnvironment('API_BASE_URL');

/// The hosted server (Railway), used by release builds by default.
const String _productionBaseUrl = 'https://massar-api-production.up.railway.app';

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

  return _productionBaseUrl;
}

/// The full address of an image the API gave us. Uploaded images come as
/// relative `/storage/...` paths; Google/Facebook avatars are full URLs.
String imageUrl(String path) =>
    path.startsWith('http') ? path : '${getBaseUrl()}$path';
