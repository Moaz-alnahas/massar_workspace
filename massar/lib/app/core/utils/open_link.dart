import 'package:flutter/material.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens [url] in its own app or the browser; shows a snackbar when it
/// cannot.
Future<void> openLink(BuildContext context, String url) async {
  final messenger = ScaffoldMessenger.of(context);
  final message = context.s.couldNotOpenLink;
  var opened = false;
  try {
    opened = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {
    opened = false;
  }
  if (!opened) {
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }
}
