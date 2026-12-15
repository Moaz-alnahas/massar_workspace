import 'package:flutter/material.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/widget/custom_btn.dart';
import 'package:massar/app/core/widget/helper_text.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/app_spacing.dart';

class ErrorScreen extends StatelessWidget {
  final bool loading;
  final VoidCallback onRetry;
  const ErrorScreen({
    super.key,
    required this.onRetry,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Center(
          child: Image.asset(
            "assets/images/errors.png",
            width: 200.h,
            height: 200.h,
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          child: HelperText(context.s.retryHelp, center: true),
        ),
        CustomButton(
          widget: Text(
            context.s.tryAgain,
            style: TextStyle(
              color: context.appColors.onButton,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          height: 45.h,
          width: 150.h,
          borderRadius: 16.h,
          isLoading: loading,
          onPressed: onRetry,
        )
      ],
    );
  }
}
