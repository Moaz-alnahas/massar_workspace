import 'package:flutter/material.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/widget/app_network_image.dart';
import 'package:massar/app/core/widget/place_phone_line.dart';
import 'package:massar/app/screens/place_details/view/place_details_screen.dart';
import 'package:massar/app/screens/place_details/widget/rating_stars.dart';

/// One place in a list (a city's preview and its full list): photo or type
/// icon, name in the app's language, type, stars and the phone number with a
/// Call button. Tapping the card opens the place.
class PlaceListCard extends StatelessWidget {
  final Place place;

  /// Ignores taps (the loading skeleton).
  final bool enabled;

  const PlaceListCard({super.key, required this.place, this.enabled = true});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final s = context.s;
    final radius = BorderRadius.circular(16.h);
    final thumb = 76.h;

    return Material(
      color: colors.card,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled
            ? () => PlaceDetailsScreen.open(
                  context,
                  placeId: place.id,
                  preview: place,
                )
            : null,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: colors.divider),
          ),
          padding: EdgeInsets.all(AppSpacing.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12.h),
                child: place.images.isNotEmpty
                    ? AppNetworkImage(
                        place.images.first,
                        width: thumb,
                        height: thumb,
                      )
                    : Container(
                        width: thumb,
                        height: thumb,
                        color: colors.accent.withValues(alpha: 0.12),
                        child: Icon(
                          place.isRestaurant
                              ? Icons.restaurant_rounded
                              : Icons.hotel_rounded,
                          color: colors.accent,
                          size: 30.h,
                        ),
                      ),
              ),
              SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      place.nameFor(arabic: s.isArabic),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.onCard,
                        fontSize: 15.h,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: AppSpacing.xxs),
                    Row(
                      children: [
                        Text(
                          s.placeType(place.type),
                          style: TextStyle(
                            color: colors.muted,
                            fontSize: 12.h,
                          ),
                        ),
                        SizedBox(width: AppSpacing.xs),
                        RatingStars(rating: place.rating, size: 13.h),
                        SizedBox(width: AppSpacing.xxs),
                        Flexible(
                          child: Text(
                            place.ratingsCount > 0
                                ? '${place.rating.toStringAsFixed(1)} · ${place.ratingsCount}'
                                : '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: colors.muted,
                              fontSize: 11.h,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: AppSpacing.xxs),
                    if (place.hasPhone)
                      PlacePhoneLine(place: place, showCall: false)
                    else
                      Padding(
                        padding: EdgeInsets.only(top: AppSpacing.xxs),
                        child: Row(
                          children: [
                            Icon(
                              Icons.phone_disabled_outlined,
                              size: 14.h,
                              color: colors.muted,
                            ),
                            SizedBox(width: AppSpacing.xxs),
                            Text(
                              s.noPhoneYet,
                              style: TextStyle(
                                fontSize: 12.h,
                                color: colors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              if (place.hasPhone)
                Padding(
                  padding: EdgeInsetsDirectional.only(start: AppSpacing.xs),
                  child: IconButton.filledTonal(
                    key: ValueKey('call_${place.id}'),
                    tooltip: s.callNumber(place.phone!.trim()),
                    onPressed: enabled
                        ? () => callPhone(context, place.phone!.trim())
                        : null,
                    icon: Icon(Icons.call_rounded, size: 20.h),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
