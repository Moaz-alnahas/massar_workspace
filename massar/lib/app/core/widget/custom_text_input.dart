import 'package:flutter/material.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';

class CustomTextInput extends StatelessWidget {
  final String hint;
  final IconData? icon;
  final TextEditingController? controller;
  final TextInputType keyboardType;
  final bool isPassword;
  final TextStyle? textStyle;

  /// Defaults to the direction of the active language (left-to-right in
  /// English, right-to-left in Arabic).
  final TextDirection? textDirection;
  final void Function(String)? onChanged;
  final void Function(String)? onSubmitted;
  final TextInputAction? textInputAction;
  const CustomTextInput({
    super.key,
    required this.hint,
    this.icon,
    this.controller,
    this.textStyle,
    this.textDirection,
    this.onChanged,
    this.onSubmitted,
    this.textInputAction,
    this.keyboardType = TextInputType.text,
    this.isPassword = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: colors.field,
        borderRadius: BorderRadius.circular(16.h),
      ),
      child: Directionality(
        textDirection: textDirection ?? Directionality.of(context),
        child: TextField(
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          textInputAction: textInputAction,
          controller: controller,
          keyboardType: keyboardType,
          obscureText: isPassword,
          style: textStyle ?? TextStyle(color: colors.onField),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: colors.muted),
            border: InputBorder.none,
          ),
        ),
      ),
    );
  }
}
