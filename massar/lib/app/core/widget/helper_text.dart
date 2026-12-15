import 'package:flutter/material.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';

/// One short line that tells the user what an action or section does
/// ("Call to book a table or ask about an offer."). Put it right above (or
/// under) the button or list it explains, so every screen explains itself
/// the same quiet way.
class HelperText extends StatelessWidget {
  final String text;
  final IconData icon;

  /// Centres the line (under a centred button or message).
  final bool center;

  /// Text colour; defaults to the muted page colour.
  final Color? color;

  const HelperText(
    this.text, {
    super.key,
    this.icon = Icons.info_outline_rounded,
    this.center = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final tint = color ?? context.appColors.muted;
    final style = TextStyle(fontSize: 12.5.h, height: 1.4, color: tint);

    if (center) {
      return Text(text, textAlign: TextAlign.center, style: style);
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(top: 1.5.h),
          child: Icon(icon, size: 15.h, color: tint),
        ),
        SizedBox(width: AppSpacing.xxs + 2),
        Expanded(child: Text(text, style: style)),
      ],
    );
  }
}

/// A section title with an optional [helper] line under it, and an optional
/// [trailing] widget (e.g. a count) at the end of the title row.
class SectionHeader extends StatelessWidget {
  final String title;
  final String? helper;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  const SectionHeader({
    super.key,
    required this.title,
    this.helper,
    this.trailing,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 18.h,
                    fontWeight: FontWeight.w600,
                    color: colors.onScreen,
                  ),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          if (helper != null) ...[
            SizedBox(height: AppSpacing.xxs),
            HelperText(helper!),
          ],
        ],
      ),
    );
  }
}
