import 'package:dio/dio.dart' show FormData;
import 'package:flutter/foundation.dart';

/// Developer log. Prints only in debug builds: a release build writes nothing,
/// so nothing about a user ever lands in the phone's system log.
void appLog(String message) {
  if (kDebugMode) debugPrint(message);
}

/// Names whose values are never printed, even while developing.
const _secretKeys = {
  'password',
  'password_confirmation',
  'old_password',
  'new_password',
  'new_password_confirmation',
  'current_password',
  'token',
  'access_token',
  'authorization',
  'code',
  'otp',
};

/// A copy of [data] that is safe to print: secrets become `***` and uploaded
/// files are only counted.
Object? redact(Object? data) {
  if (data is FormData) {
    final fields = data.fields.map((f) => f.key).join(', ');
    return '<form fields: $fields; files: ${data.files.length}>';
  }
  if (data is Map) {
    return {
      for (final entry in data.entries)
        entry.key: _secretKeys.contains('${entry.key}'.toLowerCase())
            ? '***'
            : redact(entry.value),
    };
  }
  if (data is Iterable) return data.map(redact).toList();
  return data;
}
