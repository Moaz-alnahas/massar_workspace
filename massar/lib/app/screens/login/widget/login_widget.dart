import 'package:flutter/material.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/color_manager.dart';

Widget loginGoogle(BuildContext context) {
  return Row(
    spacing: AppSpacing.sm,
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Text(
        context.s.registerGoogle,
        style: TextStyle(
          color: context.appColors.onField,
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      ),
      Image.asset(
        "assets/images/Google.png",
        width: 20,
        height: 20,
      )
    ],
  );
}

Widget loginFacebook(BuildContext context) {
  return Row(
    spacing: AppSpacing.sm,
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Text(
        context.s.registerFacebook,
        style: TextStyle(
          color: ColorManager.white,
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      ),
      Image.asset(
        "assets/images/Facebook.png",
        width: 20,
        height: 20,
      )
    ],
  );
}
