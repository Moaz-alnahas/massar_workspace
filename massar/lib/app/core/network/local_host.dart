import 'package:flutter/foundation.dart';

String getBaseUrl() {
  if (kDebugMode) {
    return "http://192.168.1.8:8000";
  }

  return "http://192.168.1.8:8000";
}
