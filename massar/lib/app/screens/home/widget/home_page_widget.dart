import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/widget/curtain_slide_route.dart';
import 'package:massar/app/core/widget/gold_chip.dart';
import 'package:massar/app/core/widget/helper_text.dart';
import 'package:massar/app/core/widget/offer_banner.dart';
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

            // The last page is always the invitation to advertise.
            final pages = offers.length + 1;

            if (!skeleton) _startAutoScroll(pages);

            return SizedBox(
              height: 132.h,
              child: PageView.builder(
                controller: _pageController,
                itemCount: pages,
                padEnds: false,
                onPageChanged: (index) => _currentPage = index,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: EdgeInsetsDirectional.only(
                      start: index == 0 ? AppSpacing.lg : AppSpacing.xxs,
                      end: AppSpacing.xxs,
                      bottom: AppSpacing.xs,
                    ),
                    child: index == offers.length
                        ? const AdvertiseBanner()
                        : OfferBanner(
                            offer: offers[index],
                            onTap: skeleton
                                ? null
                                : () => openOffer(context, offers[index]),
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

/// The governorates, three in a row. The one opened last (the capital at
/// first) is gold.
class Provinces extends StatefulWidget {
  /// Shown instead of the bloc's provinces: the loading skeleton passes
  /// stand-in provinces here.
  final List<ProvinceData>? provinces;

  const Provinces({super.key, this.provinces});

  @override
  State<Provinces> createState() => _ProvincesState();
}

class _ProvincesState extends State<Provinces> {
  int? _lastOpened;

  void _open(ProvinceData province) {
    setState(() => _lastOpened = province.id);
    Navigator.of(context)
        .push(CurtainSlideRoute(page: CitiesScreen(id: province.id)));
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;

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
            final provinces = widget.provinces ?? state.provinces;

            if (provinces.isEmpty) {
              return Padding(
                padding: AppSpacing.screenH,
                child:
                    HelperText(s.noCities, icon: Icons.location_off_outlined),
              );
            }

            final gold = _lastOpened ?? provinces.first.id;
            return Padding(
              padding: AppSpacing.screenH,
              child: LayoutBuilder(
                builder: (context, box) {
                  final gap = AppSpacing.xs;
                  // Rounded down, so three always fit in the row.
                  final width = ((box.maxWidth - gap * 2) / 3).floorToDouble();
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final province in provinces)
                        SizedBox(
                          width: width,
                          child: GoldChip(
                            key: ValueKey('province_${province.id}'),
                            label: province.nameFor(arabic: s.isArabic),
                            icon: Icons.location_on_outlined,
                            selected: widget.provinces == null &&
                                province.id == gold,
                            onTap: widget.provinces == null
                                ? () => _open(province)
                                : null,
                          ),
                        ),
                    ],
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
