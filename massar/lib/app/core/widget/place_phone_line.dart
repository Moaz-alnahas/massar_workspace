import 'package:flutter/material.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens the phone app with [phone]; shows a snackbar when it cannot.
Future<void> callPhone(BuildContext context, String phone) async {
  final messenger = ScaffoldMessenger.of(context);
  final failed = context.s.couldNotCall;
  final number = phone.replaceAll(RegExp(r'[^\d+]'), '');

  var opened = false;
  try {
    opened = await launchUrl(Uri(scheme: 'tel', path: number));
  } catch (_) {
    opened = false;
  }
  if (!opened) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(failed)));
  }
}

/// The place's phone number on a list card (any place type). Builds nothing
/// when the place has no number.
class PlacePhoneLine extends StatelessWidget {
  final Place place;

  /// Adds a small "Call" button after the number.
  final bool showCall;

  const PlacePhoneLine({super.key, required this.place, this.showCall = true});

  @override
  Widget build(BuildContext context) {
    if (!place.hasPhone) return const SizedBox.shrink();
    final colors = context.appColors;

    return Padding(
      padding: EdgeInsets.only(top: AppSpacing.xxs),
      child: Row(
        children: [
          Icon(Icons.phone_outlined, size: 14.h, color: colors.muted),
          SizedBox(width: AppSpacing.xxs),
          Flexible(
            child: Text(
              place.phone!.trim(),
              textDirection: TextDirection.ltr,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12.h, color: colors.onCard),
            ),
          ),
          if (showCall) ...[
            SizedBox(width: AppSpacing.xs),
            // A small "Call" pill: the whole card stays tappable for details.
            Material(
              color: colors.accent.withValues(alpha: 0.14),
              shape: const StadiumBorder(),
              child: InkWell(
                key: ValueKey('call_line_${place.id}'),
                customBorder: const StadiumBorder(),
                onTap: () => callPhone(context, place.phone!.trim()),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: 2.h,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.call_rounded, size: 13.h, color: colors.accent),
                      SizedBox(width: 2.h),
                      Text(
                        context.s.call,
                        style: TextStyle(
                          fontSize: 11.h,
                          fontWeight: FontWeight.w600,
                          color: colors.accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
