import 'package:flutter/material.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';

/// A rounded button with an icon: quiet when off, gold when [selected]. Used
/// for the governorates and the category filters.
class GoldChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback? onTap;

  const GoldChip({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final shape = StadiumBorder(
      side: BorderSide(
        color: selected ? colors.accent : colors.divider,
        width: selected ? 1.4 : 1,
      ),
    );

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected
            ? Color.alphaBlend(
                colors.accent.withValues(alpha: 0.2), colors.card)
            : colors.card,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: 9.h,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 16.h,
                  color: selected ? colors.accent : colors.muted,
                ),
                SizedBox(width: 6.h),
                Flexible(
                  // A long name ("Deir ez-Zor") shrinks to fit its column.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: TextStyle(
                        color: selected ? colors.accent : colors.onCard,
                        fontSize: 13.h,
                        fontWeight:
                            selected ? FontWeight.w600 : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// All, then every category, in one line that scrolls sideways.
class CategoryChips extends StatelessWidget {
  /// Null: all.
  final String? selected;
  final ValueChanged<String?>? onSelected;

  const CategoryChips({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final s = context.s;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: AppSpacing.screenH,
      child: Row(
        spacing: AppSpacing.xs,
        children: [
          for (final id in [null, ...PlaceCategory.all])
            GoldChip(
              key: ValueKey('chip_${id ?? 'all'}'),
              label: id == null ? s.all : s.categoryName(id),
              icon: id == null
                  ? Icons.auto_awesome_rounded
                  : PlaceCategory.icon(id),
              selected: selected == id,
              onTap: onSelected == null ? null : () => onSelected!(id),
            ),
        ],
      ),
    );
  }
}

/// A small gold label ("Heritage Souqs").
class GoldTag extends StatelessWidget {
  final String text;

  const GoldTag(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final gold = context.appColors.accent;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.h, vertical: 2.h),
      decoration: BoxDecoration(
        color: gold.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20.h),
        border: Border.all(color: gold.withValues(alpha: 0.45)),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: gold,
          fontSize: 11.h,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
