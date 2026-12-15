import 'package:flutter/material.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/widget/price_tag.dart';

/// Type, rating, price range and opening hours, in one card.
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
          Row(
            children: [
              _TypeChip(type: place.type),
            ],
          ),
          Divider(height: AppSpacing.xl, color: colors.divider),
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
              _hours(context) ?? s.notSpecified,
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
                place.address!,
                textAlign: TextAlign.end,
                maxLines: 2,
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
              label: s.cities,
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
        Icon(icon, size: 20.h, color: colors.muted),
        SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            label,
            style: TextStyle(fontSize: 13.h, color: colors.muted),
          ),
        ),
        Flexible(child: child),
      ],
    );
  }
}

class _TypeChip extends StatelessWidget {
  final String type;

  const _TypeChip({required this.type});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: colors.accent.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20.h),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            type == 'hotel' ? Icons.hotel_outlined : Icons.restaurant_outlined,
            size: 15.h,
            color: colors.accent,
          ),
          SizedBox(width: AppSpacing.xxs),
          Text(
            context.s.placeType(type),
            style: TextStyle(
              fontSize: 13.h,
              fontWeight: FontWeight.w600,
              color: colors.accent,
            ),
          ),
        ],
      ),
    );
  }
}
