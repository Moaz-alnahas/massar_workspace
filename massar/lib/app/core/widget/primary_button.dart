import 'package:flutter/material.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/widget/custom_btn.dart';

/// The big rounded button at the bottom of a form ("Login", "Save",
/// "Verify"). [destructive] gives it the warning colour, for deleting something.
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool destructive;

  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return CustomButton(
      widget: Text(
        label,
        style: TextStyle(
          color: colors.onButton,
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
      ),
      backgroundColor: destructive ? colors.error : null,
      height: 60.h,
      borderRadius: 16.h,
      isLoading: isLoading,
      onPressed: onPressed,
    );
  }
}
