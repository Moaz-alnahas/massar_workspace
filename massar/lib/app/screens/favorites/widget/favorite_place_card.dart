import 'package:flutter/material.dart';
import 'package:massar/app/core/widget/place_phone_line.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/screens/place_details/view/place_details_screen.dart';
import 'package:massar/app/core/widget/app_network_image.dart';
import 'package:massar/app/core/widget/favorite_button.dart';

/// One row of the Favorites tab: photo, name, type, rating and the heart
/// (tap it to remove the place from favorites).
class FavoritePlaceCard extends StatelessWidget {
  final Place place;

  const FavoritePlaceCard({super.key, required this.place});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Material(
      color: colors.card,
      borderRadius: BorderRadius.circular(16.h),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => PlaceDetailsScreen.open(
          context,
          placeId: place.id,
          preview: place,
        ),
        child: Row(
          children: [
            AppNetworkImage(
              place.images.isNotEmpty ? place.images.first : '',
              width: 96.h,
              height: 96.h,
            ),
            SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    place.nameFor(arabic: context.s.isArabic),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.onCard,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: AppSpacing.xxs),
                  Text(
                    context.s.placeType(place.type),
                    style: TextStyle(color: colors.muted, fontSize: 12),
                  ),
                  SizedBox(height: AppSpacing.xxs),
                  Row(
                    children: [
                      Icon(Icons.star_rounded, color: colors.accent, size: 18),
                      SizedBox(width: AppSpacing.xxs),
                      Text(
                        place.rating.toStringAsFixed(1),
                        style: TextStyle(color: colors.onCard, fontSize: 13),
                      ),
                      if (place.ratingsCount > 0) ...[
                        SizedBox(width: AppSpacing.xxs),
                        Text(
                          '(${place.ratingsCount})',
                          style: TextStyle(color: colors.muted, fontSize: 12),
                        ),
                      ],
                    ],
                  ),
                  PlacePhoneLine(place: place),
                ],
              ),
            ),
            FavoriteButton(place: place, color: colors.onCard),
          ],
        ),
      ),
    );
  }
}
