import 'package:flutter/material.dart';
import 'package:massar/app/core/resource/color_manager.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';

Widget loginGoogle(BuildContext context) {
  return Row(
    spacing: 10.h,
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Text(
        "Register Google",
        style: TextStyle(
          color: ColorManager.black,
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
    spacing: 10.h,
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Text(
        "Register Facebook",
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
