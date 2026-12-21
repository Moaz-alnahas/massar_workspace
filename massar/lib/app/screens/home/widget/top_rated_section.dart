import 'package:flutter/material.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/widget/app_network_image.dart';
import 'package:massar/app/core/widget/helper_text.dart';
import 'package:massar/app/screens/place_details/view/place_details_screen.dart';
import 'package:massar/app/screens/place_details/widget/rating_stars.dart';

/// "Top rated restaurants": a title and a horizontal
/// strip of place cards, best rated first. Hidden when [places] is empty.
class TopRatedSection extends StatelessWidget {
  final String title;
  final List<Place> places;

  const TopRatedSection({
    super.key,
    required this.title,
    required this.places,
  });

  @override
  Widget build(BuildContext context) {
    if (places.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: EdgeInsets.only(bottom: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: title,
            helper: context.s.topRatedHelp,
            padding: AppSpacing.screenH,
          ),
          SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 215.h,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: AppSpacing.screenH,
              itemCount: places.length,
              separatorBuilder: (_, __) => SizedBox(width: AppSpacing.sm),
              itemBuilder: (context, i) => TopRatedCard(
                place: places[i],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One place in a top-rated strip: photo, name, city, stars and count.
class TopRatedCard extends StatelessWidget {
  final Place place;

  const TopRatedCard({super.key, required this.place});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final s = context.s;
    final radius = BorderRadius.circular(18.h);

    return SizedBox(
      width: 162.h,
      child: Material(
        color: colors.card,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => PlaceDetailsScreen.open(
            context,
            placeId: place.id,
            preview: place,
          ),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(color: colors.divider),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PlaceImage(place, height: 100.h, width: double.infinity),
                Padding(
                  padding: EdgeInsets.all(AppSpacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        place.nameFor(arabic: s.isArabic),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.h,
                          fontWeight: FontWeight.w600,
                          color: colors.onCard,
                        ),
                      ),
                      if (place.provinceName != null) ...[
                        SizedBox(height: AppSpacing.xxs),
                        Row(
                          children: [
                            Icon(
                              Icons.map_outlined,
                              size: 13.h,
                              color: colors.muted,
                            ),
                            SizedBox(width: AppSpacing.xxs),
                            Expanded(
                              child: Text(
                                place.provinceNameFor(arabic: s.isArabic)!,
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
                      Row(
                        children: [
                          RatingStars(rating: place.rating, size: 14.h),
                          SizedBox(width: AppSpacing.xxs),
                          Text(
                            place.rating.toStringAsFixed(1),
                            style: TextStyle(
                              fontSize: 12.h,
                              fontWeight: FontWeight.w600,
                              color: colors.onCard,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: AppSpacing.xxs),
                      Text(
                        s.ratingsCount(place.ratingsCount),
                        maxLines: 1,
                        style: TextStyle(fontSize: 11.h, color: colors.muted),
                      ),
                    ],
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
