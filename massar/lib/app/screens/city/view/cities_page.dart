import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/di.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/widget/error_screen.dart';
import 'package:massar/app/screens/city/bloc/cities_bloc.dart';
import 'package:massar/app/screens/city/bloc/cities_event.dart';
import 'package:massar/app/screens/city/bloc/cities_state.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/widget/place_list_card.dart';
import 'package:massar/app/screens/city_places/view/city_places_screen.dart';
import 'package:massar/app/core/widget/helper_text.dart';
import 'package:massar/app/core/widget/offer_card.dart';
import 'package:massar/app/screens/home/widget/home_page_widget.dart'
    show openOffer;
import 'package:massar/app/core/widget/app_network_image.dart';
import 'package:massar/app/core/widget/app_skeleton.dart';
import 'package:massar/app/core/resource/app_spacing.dart';

class CitiesScreen extends StatelessWidget {
  final int id;
  const CitiesScreen({
    super.key,
    required this.id,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider<CitiesBloc>(
      create: (context) =>
          locator<CitiesBloc>()..add(LoadProvinceDetailsEvent(id)),
      child: BlocBuilder<CitiesBloc, CitiesState>(
        builder: (context, state) {
          return Scaffold(
            body: _buildBody(context, state),
          );
        },
      ),
    );
  }

  Widget _buildBody(BuildContext context, CitiesState state) {
    final province = state.citiesData;

    if (state.status.isSuccess && province != null) {
      return _page(_ProvinceDetails(province: province));
    }

    if (state.status.isFailure) {
      return Center(
        child: ErrorScreen(
          loading: state.status.isInProgress,
          onRetry: () {
            context.read<CitiesBloc>().add(LoadProvinceDetailsEvent(id));
          },
        ),
      );
    }

    // Loading: the same page with stand-in content, as shimmering bones.
    return _page(
      _ProvinceDetails(province: SkeletonData.province(), loading: true),
    );
  }

  Widget _page(Widget child) => SafeArea(
        child: SingleChildScrollView(
          padding: AppSpacing.screen,
          child: child,
        ),
      );
}

class _ProvinceDetails extends StatelessWidget {
  final ProvinceData province;

  /// Draws everything but the back button as a skeleton.
  final bool loading;

  const _ProvinceDetails({required this.province, this.loading = false});

  /// "2026-11-07" from the API's timestamp; null when it cannot be read.
  String? get _updatedDate {
    final date = DateTime.tryParse(province.updatedAt)?.toLocal();
    if (date == null) return null;

    String two(int n) => n.toString().padLeft(2, '0');
    return '${date.year}-${two(date.month)}-${two(date.day)}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final s = context.s;
    final updated = _updatedDate;
    final cityName = province.nameFor(arabic: s.isArabic);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              onPressed: () => Navigator.maybePop(context),
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              icon: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: colors.onScreen,
                size: 20.h,
              ),
            ),
            Flexible(
              child: AppSkeleton(
                enabled: loading,
                child: Text(
                  cityName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.onScreen,
                    fontSize: 22.h,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            SizedBox(width: 48.h),
          ],
        ),
        SizedBox(height: AppSpacing.md),
        AppSkeleton(
          enabled: loading,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(20.h),
                child: AppNetworkImage(
                  province.image,
                  width: double.infinity,
                  height: 200.h,
                ),
              ),
              Center(
                child: Padding(
                  padding: EdgeInsets.only(top: AppSpacing.md),
                  child: Text(
                    s.aboutPlace(cityName),
                    style: TextStyle(
                      color: colors.onScreen,
                      fontWeight: FontWeight.bold,
                      fontSize: 20.h,
                    ),
                  ),
                ),
              ),
              SizedBox(height: AppSpacing.xs),
              Text(
                province.descriptionFor(arabic: s.isArabic),
                style: TextStyle(color: colors.onScreen, height: 1.6),
              ),
              SizedBox(height: AppSpacing.lg),
              _InfoTile(
                  icon: Icons.place_outlined,
                  text: s.placesCount(province.placesCount)),
              if (updated != null)
                _InfoTile(icon: Icons.update, text: s.lastUpdated(updated)),
              if (province.offers.isNotEmpty) ...[
                SizedBox(height: AppSpacing.xl),
                SectionHeader(title: s.offers, helper: s.cityOffersHelp),
                SizedBox(height: AppSpacing.sm),
                for (final offer in province.offers) ...[
                  OfferCard(
                    offer: offer,
                    onTap: loading ? null : () => openOffer(context, offer),
                  ),
                  SizedBox(height: AppSpacing.sm),
                ],
              ],
              SizedBox(height: AppSpacing.xl),
              SectionHeader(
                title: s.touristPlaces,
                helper: province.places.isEmpty ? null : s.cityPlacesHelp,
              ),
              SizedBox(height: AppSpacing.sm),
              if (province.places.isEmpty)
                Center(
                  child: Text(
                    s.noPlacesYet,
                    style: TextStyle(color: colors.muted),
                  ),
                )
              else ...[
                // A short preview (the API sends the best 4); the rest are
                // one tap away, with filters.
                for (final place in province.places.take(4)) ...[
                  PlaceListCard(place: place, enabled: !loading),
                  SizedBox(height: AppSpacing.sm),
                ],
                if (province.placesCount > 0) ...[
                  SizedBox(height: AppSpacing.xs),
                  SizedBox(
                    width: double.infinity,
                    height: 50.h,
                    child: FilledButton.icon(
                      key: const ValueKey('show_all_places'),
                      onPressed: loading
                          ? null
                          : () => CityPlacesScreen.open(
                                context,
                                provinceId: province.id,
                                cityName: cityName,
                              ),
                      style: FilledButton.styleFrom(
                        backgroundColor: colors.accent,
                        foregroundColor: colors.onButton,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14.h),
                        ),
                      ),
                      icon: const Icon(Icons.list_alt_rounded),
                      label: Text(
                        s.showAllPlaces(province.placesCount),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: _TypeButton(
                          key: const ValueKey('open_restaurants'),
                          icon: Icons.restaurant_rounded,
                          label: province.restaurantsCount != null
                              ? s.filterCount(
                                  s.restaurants, province.restaurantsCount!)
                              : s.restaurants,
                          onTap: loading
                              ? null
                              : () => CityPlacesScreen.open(
                                    context,
                                    provinceId: province.id,
                                    cityName: cityName,
                                    initialType: 'restaurant',
                                  ),
                        ),
                      ),
                      SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _TypeButton(
                          key: const ValueKey('open_hotels'),
                          icon: Icons.hotel_rounded,
                          label: province.hotelsCount != null
                              ? s.filterCount(s.hotels, province.hotelsCount!)
                              : s.hotels,
                          onTap: loading
                              ? null
                              : () => CityPlacesScreen.open(
                                    context,
                                    provinceId: province.id,
                                    cityName: cityName,
                                    initialType: 'hotel',
                                  ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// A rounded line of information ("Places: 3").
class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoTile({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Padding(
      padding: EdgeInsets.only(top: AppSpacing.sm),
      child: Container(
        width: double.infinity,
        height: 56.h,
        padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
        decoration: BoxDecoration(
          color: colors.card,
          borderRadius: BorderRadius.circular(18.h),
        ),
        child: Row(
          children: [
            Icon(icon, color: colors.accent),
            SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: colors.onCard,
                  fontSize: 15.h,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Restaurants (12)" / "Hotels (3)": opens the full list on that filter.
class _TypeButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _TypeButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return SizedBox(
      height: 48.h,
      child: OutlinedButton.icon(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.onScreen,
          side: BorderSide(color: colors.divider, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14.h),
          ),
        ),
        icon: Icon(icon, size: 18.h, color: colors.accent),
        label: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
