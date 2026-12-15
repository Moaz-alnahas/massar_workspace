import 'package:flutter/material.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/resource/app_colors.dart';

/// The red message under a form ("The code is incorrect."), translated when
/// the app knows the text. Draws nothing when there is no [message].
class FormErrorText extends StatelessWidget {
  final String? message;
  final bool centered;

  const FormErrorText(this.message, {super.key, this.centered = false});

  @override
  Widget build(BuildContext context) {
    final text = message;
    if (text == null) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.only(top: AppSpacing.sm),
      child: Text(
        context.s.message(text),
        textAlign: centered ? TextAlign.center : null,
        style: TextStyle(color: context.appColors.error, fontSize: 13),
      ),
    );
  }
}
