import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/bloc/app_bloc.dart';
import 'package:massar/app/core/bloc/app_state.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/widget/app_network_image.dart';
import 'package:massar/app/core/widget/curtain_slide_route.dart';
import 'package:massar/app/core/widget/favorite_button.dart';
import 'package:massar/app/core/widget/gold_chip.dart';
import 'package:massar/app/screens/login/view/login_screen.dart';
import 'package:massar/app/screens/place_details/view/place_details_screen.dart';

/// One place in a city's list: category, name, a short description and the
/// period, with the photo and the heart at the end. Tapping it opens the
/// place.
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
    final tag = s.placeTag(place);
    final era = place.eraFor(arabic: s.isArabic);
    final photo = 116.h;

    return Material(
      color: colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: colors.divider),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled
            ? () => PlaceDetailsScreen.open(
                  context,
                  placeId: place.id,
                  preview: place,
                )
            : null,
        // The text sets the height; the photo fills it.
        child: Stack(
          children: [
            Container(
              constraints: BoxConstraints(minHeight: 132.h),
              padding: AppSpacing.card,
              margin: EdgeInsetsDirectional.only(end: photo),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (tag.isNotEmpty) ...[
                        GoldTag(tag),
                        SizedBox(height: 6.h),
                      ],
                      Text(
                        place.nameFor(arabic: s.isArabic),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.onCard,
                          fontSize: 15.h,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        place.summaryFor(arabic: s.isArabic),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.muted,
                          fontSize: 12.h,
                          height: 1.4,
                        ),
                      ),
                      SizedBox(height: AppSpacing.xs),
                    ],
                  ),
                  Row(
                    children: [
                      if (era != null) ...[
                        Icon(
                          Icons.account_balance_outlined,
                          size: 14.h,
                          color: colors.muted,
                        ),
                        SizedBox(width: AppSpacing.xxs),
                      ],
                      Expanded(
                        child: Text(
                          era ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: colors.onCard,
                            fontSize: 11.h,
                          ),
                        ),
                      ),
                      SizedBox(width: AppSpacing.xxs),
                      Text(
                        s.details,
                        style: TextStyle(
                          color: colors.accent,
                          fontSize: 12.h,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(width: 2.h),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 14.h,
                        color: colors.accent,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            PositionedDirectional(
              top: 0,
              bottom: 0,
              end: 0,
              width: photo,
              child: PlaceImage(place, decodeHeight: 160.h),
            ),
            PositionedDirectional(
              top: 0,
              end: 0,
              child: PlaceHeart(place: place, enabled: enabled),
            ),
          ],
        ),
      ),
    );
  }
}

/// The heart over a photo. Guests are taken to the login screen, because
/// favorites belong to an account.
class PlaceHeart extends StatelessWidget {
  final Place place;
  final bool enabled;

  const PlaceHeart({super.key, required this.place, this.enabled = true});

  @override
  Widget build(BuildContext context) {
    // A dark circle, so a white heart shows on any photo in both modes.
    return Padding(
      padding: EdgeInsets.all(AppSpacing.xxs),
      child: Material(
        color: Colors.black.withValues(alpha: 0.45),
        shape: const CircleBorder(),
        child: SizedBox(
          width: 40,
          height: 40,
          child: BlocBuilder<AppBloc, AppState>(
            builder: (context, auth) => enabled && auth is IsLoggedIn
                ? FavoriteButton(place: place, size: 20, color: Colors.white)
                : IconButton(
                    tooltip: context.s.addToFavorites,
                    onPressed: enabled
                        ? () => Navigator.of(context)
                            .push(CurtainSlideRoute(page: LoginScreen()))
                        : null,
                    icon: const Icon(
                      Icons.favorite_border_outlined,
                      size: 20,
                      color: Colors.white,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
