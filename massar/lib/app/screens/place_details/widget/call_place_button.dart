import 'package:flutter/material.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/widget/custom_btn.dart';
import 'package:massar/app/core/widget/place_phone_line.dart';

/// "Call the restaurant" / "Call": opens the phone app with the
/// place's number. Builds nothing when the place has no phone number, so the
/// screen never shows a button that cannot work.
class CallPlaceButton extends StatelessWidget {
  final Place place;

  const CallPlaceButton({super.key, required this.place});

  @override
  Widget build(BuildContext context) {
    if (!place.hasPhone) return const SizedBox.shrink();

    final colors = context.appColors;
    final phone = place.phone!.trim();

    return CustomButton(
      height: 52.h,
      borderRadius: 14.h,
      icon: Icon(Icons.call_rounded, size: 20.h, color: colors.onButton),
      widget: Flexible(
        // Shrinks to fit rather than being cut.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            context.s.callPlace(place.type),
            maxLines: 1,
            style: TextStyle(
              color: colors.onButton,
              fontSize: 16.h,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
      onPressed: () => callPhone(context, phone),
    );
  }
}
