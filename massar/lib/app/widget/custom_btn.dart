import 'package:flutter/material.dart';

class CustomButton extends StatelessWidget {
  final Widget widget;
  final VoidCallback? onPressed;

  final bool isEnabled;
  final bool isLoading;

  final Color backgroundColor;
  final Color disabledColor;
  final Color textColor;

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
    this.backgroundColor = const Color.fromRGBO(29, 29, 29, 1),
    this.disabledColor = Colors.grey,
    this.textColor = Colors.white,
    this.height = 56,
    this.width = double.infinity,
    this.borderRadius = 12,
    this.textStyle,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final bool canPress = isEnabled && !isLoading;

    return SizedBox(
      width: width,
      height: height,
      child: ElevatedButton(
        onPressed: canPress ? onPressed : null,
        style: ElevatedButton.styleFrom(
          elevation: 0,
          backgroundColor: canPress ? backgroundColor : disabledColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadius),
          ),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: isLoading
              ? const SizedBox(
                  key: ValueKey("loading"),
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : Row(
                  key: const ValueKey("content"),
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null) ...[
                      icon!,
                      const SizedBox(width: 8),
                    ],
                    widget,
                  ],
                ),
        ),
      ),
    );
  }
}
