import 'package:flutter/material.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/widget/app_network_image.dart';

/// One offer: photo with the discount badge, title, the restaurant it
/// belongs to, and the price before and after the discount.
///
/// Used on Home (carousel), on a city and on the place itself, so an offer
/// looks the same wherever it is shown.
class OfferCard extends StatelessWidget {
  final OfferData offer;
  final VoidCallback? onTap;

  /// Draws an accent border: the offer the user tapped to get here.
  final bool highlighted;

  /// Shows the restaurant's name under the title (off on the restaurant's
  /// own page, where it is obvious).
  final bool showPlace;

  /// Height of the photo.
  final double? imageHeight;

  const OfferCard({
    super.key,
    required this.offer,
    this.onTap,
    this.highlighted = false,
    this.showPlace = true,
    this.imageHeight,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final radius = BorderRadius.circular(18.h);
    final placeName =
        offer.place?.nameFor(arabic: context.s.isArabic) ??
            offer.provinceNameFor(arabic: context.s.isArabic);

    return Material(
      color: colors.card,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: highlighted ? colors.accent : colors.divider,
              width: highlighted ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                children: [
                  AppNetworkImage(
                    offer.image,
                    height: imageHeight ?? 120.h,
                    width: double.infinity,
                  ),
                  PositionedDirectional(
                    top: AppSpacing.xs,
                    start: AppSpacing.xs,
                    child: DiscountBadge(discount: offer.discount),
                  ),
                ],
              ),
              Padding(
                padding: EdgeInsets.all(AppSpacing.sm),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      offer.titleFor(arabic: context.s.isArabic),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15.h,
                        fontWeight: FontWeight.w600,
                        color: colors.onCard,
                      ),
                    ),
                    if (showPlace && placeName != null) ...[
                      SizedBox(height: AppSpacing.xxs),
                      Row(
                        children: [
                          Icon(
                            offer.targetPlaceId != null
                                ? Icons.storefront_outlined
                                : Icons.location_city_outlined,
                            size: 14.h,
                            color: colors.muted,
                          ),
                          SizedBox(width: AppSpacing.xxs),
                          Expanded(
                            child: Text(
                              placeName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.h,
                                color: colors.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    SizedBox(height: AppSpacing.xs),
                    OfferPriceLine(offer: offer),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "20% OFF" on a solid colour, readable over any photo.
class DiscountBadge extends StatelessWidget {
  final double discount;
  final double? fontSize;

  const DiscountBadge({super.key, required this.discount, this.fontSize});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: colors.success,
        borderRadius: BorderRadius.circular(8.h),
      ),
      child: Text(
        context.s.percentOff(formatNumber(discount)),
        style: TextStyle(
          color: colors.onSuccess,
          fontSize: fontSize ?? 12.h,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// New price, old price struck through, and how much the user saves.
class OfferPriceLine extends StatelessWidget {
  final OfferData offer;
  final bool showSaving;

  const OfferPriceLine(
      {super.key, required this.offer, this.showSaving = true});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final s = context.s;

    if (offer.price <= 0) {
      return Text(
        s.percentOff(formatNumber(offer.discount)),
        style: TextStyle(
          fontSize: 14.h,
          fontWeight: FontWeight.w600,
          color: colors.success,
        ),
      );
    }

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xxs,
      children: [
        Text(
          '\$${formatNumber(offer.finalPrice)}',
          style: TextStyle(
            fontSize: 16.h,
            fontWeight: FontWeight.w700,
            color: colors.onCard,
          ),
        ),
        if (offer.discount > 0)
          Text(
            '\$${formatNumber(offer.price)}',
            style: TextStyle(
              fontSize: 13.h,
              color: colors.muted,
              decoration: TextDecoration.lineThrough,
              decorationColor: colors.muted,
            ),
          ),
        if (showSaving && offer.saving > 0)
          Text(
            s.youSave(formatNumber(offer.saving)),
            style: TextStyle(
              fontSize: 12.h,
              fontWeight: FontWeight.w600,
              color: colors.success,
            ),
          ),
      ],
    );
  }
}
