import 'package:flutter/material.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:massar/app/core/resource/app_colors.dart';

class CustomButton extends StatelessWidget {
  final Widget widget;
  final VoidCallback? onPressed;

  final bool isEnabled;
  final bool isLoading;

  /// Default to the theme's button colors.
  final Color? backgroundColor;
  final Color disabledColor;
  final Color? textColor;

  final double height;
  final double width;
  final double borderRadius;

  final TextStyle? textStyle;
  final Widget? icon;

  const CustomButton({
    super.key,
    required this.widget,
    required this.onPressed,
    this.isEnabled = true,
    this.isLoading = false,
    this.backgroundColor,
    this.disabledColor = Colors.grey,
    this.textColor,
    this.height = 56,
    this.width = double.infinity,
    this.borderRadius = 12,
    this.textStyle,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final bool canPress = isEnabled && !isLoading;
    final colors = context.appColors;

    return SizedBox(
      width: width,
      height: height,
      child: ElevatedButton(
        onPressed: canPress ? onPressed : null,
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor:
              canPress ? (backgroundColor ?? colors.button) : disabledColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadius),
          ),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: isLoading
              ? SizedBox(
                  key: ValueKey("loading"),
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: textColor ?? colors.onButton,
                  ),
                )
              : Row(
                  key: const ValueKey("content"),
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null) ...[
                      icon!,
                      SizedBox(width: AppSpacing.xs),
                    ],
                    widget,
                  ],
                ),
        ),
      ),
    );
  }
}
