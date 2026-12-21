import 'package:flutter/material.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/widget/gold_chip.dart';
import 'package:massar/app/core/widget/price_tag.dart';

/// Category, period, price range and opening hours, in one card.
class PlaceInfoCard extends StatelessWidget {
  final Place place;

  const PlaceInfoCard({super.key, required this.place});

  String? _hours(BuildContext context) {
    final from = place.openingTime;
    final to = place.closingTime;
    if (from == null || to == null) return null;

    String format(String hhmm) {
      final parts = hhmm.split(':');
      final time = TimeOfDay(
        hour: int.tryParse(parts[0]) ?? 0,
        minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
      );
      return MaterialLocalizations.of(context).formatTimeOfDay(time);
    }

    return context.s.hoursRange(format(from), format(to));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final s = context.s;

    return Container(
      padding: EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18.h),
        border: Border.all(color: colors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GoldTag(s.placeTag(place)),
          Divider(height: AppSpacing.xl, color: colors.divider),
          for (final (icon, label, text) in [
            (Icons.history_edu_rounded, s.eraLabel, place.eraFor(arabic: s.isArabic)),
            (
              Icons.wb_twilight_rounded,
              s.bestTimeLabel,
              place.bestTimeFor(arabic: s.isArabic)
            ),
          ])
            if (text != null) ...[
              _InfoRow(
                icon: icon,
                label: label,
                child: Text(
                  text,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontSize: 14.h,
                    fontWeight: FontWeight.w500,
                    color: colors.onCard,
                  ),
                ),
              ),
              SizedBox(height: AppSpacing.sm),
            ],
          _InfoRow(
            icon: Icons.payments_outlined,
            label: s.priceRange,
            child: PriceTag(place: place, fontSize: 14.h),
          ),
          SizedBox(height: AppSpacing.sm),
          _InfoRow(
            icon: Icons.schedule_rounded,
            label: s.openingHours,
            child: Text(
              _hours(context) ??
                  (place.hoursLabel == null
                      ? s.notSpecified
                      : s.dataLabel(place.hoursLabel!)),
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 14.h,
                fontWeight: FontWeight.w500,
                color: colors.onCard,
              ),
            ),
          ),
          SizedBox(height: AppSpacing.sm),
          // The number itself, for every place type, so it can be read or
          // copied; the Call button at the bottom dials it.
          _InfoRow(
            icon: Icons.phone_outlined,
            label: s.phoneLabel,
            child: place.hasPhone
                ? SelectableText(
                    place.phone!.trim(),
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontSize: 14.h,
                      fontWeight: FontWeight.w600,
                      color: colors.onCard,
                    ),
                  )
                : Text(
                    s.noPhoneYet,
                    style: TextStyle(fontSize: 14.h, color: colors.muted),
                  ),
          ),
          if (place.address != null) ...[
            SizedBox(height: AppSpacing.sm),
            _InfoRow(
              icon: Icons.signpost_outlined,
              label: s.addressLabel,
              child: Text(
                place.addressFor(arabic: s.isArabic)!,
                textAlign: TextAlign.end,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14.h,
                  fontWeight: FontWeight.w500,
                  color: colors.onCard,
                ),
              ),
            ),
          ],
          if (place.provinceName != null) ...[
            SizedBox(height: AppSpacing.sm),
            _InfoRow(
              icon: Icons.location_on_outlined,
              label: s.city,
              child: Text(
                place.provinceNameFor(arabic: s.isArabic)!,
                style: TextStyle(
                  fontSize: 14.h,
                  fontWeight: FontWeight.w500,
                  color: colors.onCard,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Widget child;

  const _InfoRow(
      {required this.icon, required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Row(
      children: [
        Icon(icon, size: 20.h, color: colors.accent),
        SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            label,
            style: TextStyle(fontSize: 13.h, color: colors.muted),
          ),
        ),
        Expanded(
          flex: 2,
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: child,
          ),
        ),
      ],
    );
  }
}
