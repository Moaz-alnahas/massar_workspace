import 'package:flutter/material.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// Shows [child] as grey, shimmering bones while [enabled] is true: the
/// app's loading state everywhere, instead of a spinner.
///
/// Give it the real screen built from [SkeletonData] so the placeholder has
/// the same shape as the content that replaces it. Taps are ignored while it
/// loads.
class AppSkeleton extends StatelessWidget {
  final bool enabled;
  final Widget child;

  const AppSkeleton({super.key, this.enabled = true, required this.child});

  @override
  Widget build(BuildContext context) {
    final muted = context.appColors.muted;

    return Skeletonizer(
      enabled: enabled,
      effect: ShimmerEffect(
        baseColor: muted.withValues(alpha: 0.22),
        highlightColor: muted.withValues(alpha: 0.08),
      ),
      child: child,
    );
  }
}

/// Stand-in content for [AppSkeleton]. Only the length of the text matters:
/// it is never shown, it sets the size of each bone. No images, so a loading
/// screen never downloads anything.
abstract final class SkeletonData {
  static Place place([int i = 0]) => Place(
        id: -1 - i,
        name: 'Loading place name',
        type: 'restaurant',
        description:
            'A short description of the place that runs over two lines of text.',
        images: const [],
        minPrice: '0000',
        maxPrice: '0000',
        isFavorite: false,
        openingTime: '09:00',
        closingTime: '23:00',
        rating: 4.5,
        phone: '0000000000',
      );

  static List<Place> places(int count) => List.generate(count, (i) => place(i));

  static OfferData offer([int i = 0]) => OfferData(
        id: -1 - i,
        title: 'Loading offer title',
        description:
            'A short description of the offer that runs over two lines of text.',
        image: '',
        discount: 10,
        price: 1000,
        placeId: -1 - i,
        place: place(i),
      );

  static List<OfferData> offers(int count) =>
      List.generate(count, (i) => offer(i));

  static ProvinceData province([int i = 0, int places = 4]) => ProvinceData(
        id: -1 - i,
        name: const ['Province', 'City name', 'Long province', 'City'][i % 4],
        image: '',
        description:
            'A few lines about the province, long enough to fill the width of '
            'the screen two or three times while the real text loads.',
        placesCount: places,
        places: SkeletonData.places(places),
        offers: offers(places > 0 ? 2 : 0),
        createdAt: '',
        updatedAt: '2026-01-01',
      );

  static List<ProvinceData> provinces(int count) =>
      List.generate(count, (i) => province(i, 0));
}
