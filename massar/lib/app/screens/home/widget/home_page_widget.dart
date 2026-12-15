import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/widget/curtain_slide_route.dart';
import 'package:massar/app/core/widget/helper_text.dart';
import 'package:massar/app/core/widget/offer_card.dart';
import 'package:massar/app/screens/city/view/cities_page.dart';
import 'package:massar/app/screens/home/bloc/home_page_bloc.dart';
import 'package:massar/app/screens/home/bloc/home_page_state.dart';
import 'package:massar/app/screens/place_details/view/place_details_screen.dart';

/// Opens what an offer belongs to: its restaurant (scrolled to the offer),
/// or its city for a city-wide offer.
void openOffer(BuildContext context, OfferData offer) {
  final placeId = offer.targetPlaceId;
  if (placeId != null) {
    PlaceDetailsScreen.open(
      context,
      placeId: placeId,
      preview: offer.place,
      highlightOfferId: offer.id,
    );
  } else if (offer.provinceId != null) {
    Navigator.of(context).push(
      CurtainSlideRoute(page: CitiesScreen(id: offer.provinceId!)),
    );
  }
}

// ============================================================
// OFFERS
// ============================================================

class Offers extends StatefulWidget {
  /// Shown instead of the bloc's offers: the loading skeleton passes
  /// stand-in offers here.
  final List<OfferData>? offers;

  const Offers({super.key, this.offers});

  @override
  State<Offers> createState() => _OffersState();
}

class _OffersState extends State<Offers> {
  late final PageController _pageController;
  Timer? _timer;
  int _currentPage = 0;
  int _autoScrollCount = -1;

  @override
  void initState() {
    super.initState();
    // 0.9: the next offer peeks in at the edge, so users see they can swipe.
    _pageController = PageController(viewportFraction: 0.9);
  }

  void _startAutoScroll(int itemCount) {
    if (_autoScrollCount == itemCount) return;
    _autoScrollCount = itemCount;
    _timer?.cancel();
    if (itemCount <= 1) return;

    _timer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (!_pageController.hasClients) return;
      _currentPage = (_currentPage + 1) % itemCount;
      _pageController.animateToPage(
        _currentPage,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: s.offers,
          helper: s.homeOffersHelp,
          padding: AppSpacing.screenH,
        ),
        SizedBox(height: AppSpacing.sm),
        BlocBuilder<HomePageBloc, HomePageState>(
          builder: (context, state) {
            final skeleton = widget.offers != null;
            final offers = widget.offers ?? state.offers;

            if (offers.isEmpty) {
              return Padding(
                padding: AppSpacing.screenH,
                child: HelperText(s.noOffers, icon: Icons.local_offer_outlined),
              );
            }

            if (!skeleton) _startAutoScroll(offers.length);

            return SizedBox(
              height: 262.h,
              child: PageView.builder(
                controller: _pageController,
                itemCount: offers.length,
                padEnds: false,
                onPageChanged: (index) => _currentPage = index,
                itemBuilder: (context, index) {
                  final offer = offers[index];
                  return Padding(
                    padding: EdgeInsetsDirectional.only(
                      start: index == 0 ? AppSpacing.lg : AppSpacing.xxs,
                      end: AppSpacing.xxs,
                      bottom: AppSpacing.xs,
                    ),
                    child: OfferCard(
                      offer: offer,
                      onTap: skeleton ? null : () => openOffer(context, offer),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }
}

// ============================================================
// PROVINCES
// ============================================================

class Provinces extends StatelessWidget {
  /// Shown instead of the bloc's provinces: the loading skeleton passes
  /// stand-in provinces here.
  final List<ProvinceData>? provinces;

  const Provinces({super.key, this.provinces});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final colors = context.appColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: s.cities,
          helper: s.homeCitiesHelp,
          padding: AppSpacing.screenH,
        ),
        SizedBox(height: AppSpacing.sm),
        BlocBuilder<HomePageBloc, HomePageState>(
          builder: (context, state) {
            final provinces = this.provinces ?? state.provinces;

            if (provinces.isEmpty) {
              return Padding(
                padding: AppSpacing.screenH,
                child:
                    HelperText(s.noCities, icon: Icons.location_off_outlined),
              );
            }

            return Padding(
              padding: AppSpacing.screenH,
              child: Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final province in provinces)
                    Material(
                      color: colors.card,
                      shape: StadiumBorder(
                        side: BorderSide(color: colors.divider),
                      ),
                      child: InkWell(
                        customBorder: const StadiumBorder(),
                        onTap: () => Navigator.of(context).push(
                          CurtainSlideRoute(
                            page: CitiesScreen(id: province.id),
                          ),
                        ),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.location_on_outlined,
                                size: 16.h,
                                color: colors.muted,
                              ),
                              SizedBox(width: AppSpacing.xxs),
                              Text(
                                province.nameFor(arabic: s.isArabic),
                                style: TextStyle(
                                  color: colors.onCard,
                                  fontSize: 14.h,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
