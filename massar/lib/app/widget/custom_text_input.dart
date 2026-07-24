import 'package:flutter/material.dart';
import 'package:massar/app/core/resource/color_manager.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';

class CustomTextInput extends StatelessWidget {
  final String hint;
  final IconData? icon;
  final TextEditingController? controller;
  final TextInputType keyboardType;
  final bool isPassword;
  final TextStyle? textStyle;
  final TextDirection? textDirection;
  final void Function(String)? onChanged;
  const CustomTextInput({
    super.key,
    required this.hint,
    this.icon,
    this.controller,
    this.textStyle,
    this.textDirection,
    this.onChanged,
    this.keyboardType = TextInputType.text,
    this.isPassword = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 20.h, vertical: 3.h),
      decoration: BoxDecoration(
        color: ColorManager.white,
        borderRadius: BorderRadius.circular(16.h),
      ),
      child: Directionality(
        textDirection: textDirection ?? TextDirection.rtl,
        child: TextField(
          onChanged: onChanged,
          controller: controller,
          keyboardType: keyboardType,
          obscureText: isPassword,
          style: textStyle ??
              TextStyle(
                color: ColorManager.white,
              ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              color: ColorManager.grey,
            ),
            border: InputBorder.none,
          ),
        ),
      ),
    );
  }
}
