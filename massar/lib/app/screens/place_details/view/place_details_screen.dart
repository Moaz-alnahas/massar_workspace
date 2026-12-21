import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/bloc/app_bloc.dart';
import 'package:massar/app/core/bloc/app_state.dart';
import 'package:massar/app/core/di.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/widget/app_skeleton.dart';
import 'package:massar/app/core/widget/curtain_slide_route.dart';
import 'package:massar/app/core/widget/error_screen.dart';
import 'package:massar/app/core/widget/favorite_button.dart';
import 'package:massar/app/core/widget/helper_text.dart';
import 'package:massar/app/screens/place_details/bloc/place_details_bloc.dart';
import 'package:massar/app/screens/place_details/bloc/place_details_event.dart';
import 'package:massar/app/screens/place_details/bloc/place_details_state.dart';
import 'package:massar/app/screens/place_details/widget/call_place_button.dart';
import 'package:massar/app/screens/place_details/widget/directions_button.dart';
import 'package:massar/app/screens/place_rating/bloc/place_rating_bloc.dart';
import 'package:massar/app/screens/place_rating/bloc/place_rating_event.dart';
import 'package:massar/app/screens/place_rating/widget/place_rating_card.dart';
import 'package:massar/app/screens/place_details/widget/place_gallery.dart';
import 'package:massar/app/screens/place_details/widget/place_info_card.dart';
import 'package:massar/app/screens/place_details/widget/place_offers_section.dart';

/// A place, loaded from `GET /api/places/{id}`: photos,
/// rating, prices, hours, its offers and a Call button.
///
/// Open it with [PlaceDetailsScreen.open]. Pass [preview] (the place as a
/// list already had it) so the skeleton has the right shape, and
/// [highlightOfferId] when the user came from an offer: that offer is shown
/// first, outlined, and scrolled into view.
class PlaceDetailsScreen extends StatelessWidget {
  final int placeId;
  final Place? preview;
  final int? highlightOfferId;

  const PlaceDetailsScreen({
    super.key,
    required this.placeId,
    this.preview,
    this.highlightOfferId,
  });

  static Future<void> open(
    BuildContext context, {
    required int placeId,
    Place? preview,
    int? highlightOfferId,
  }) {
    return Navigator.of(context).push(
      CurtainSlideRoute(
        page: PlaceDetailsScreen(
          placeId: placeId,
          preview: preview,
          highlightOfferId: highlightOfferId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<PlaceDetailsBloc>(
          create: (_) => locator<PlaceDetailsBloc>(param1: placeId)
            ..add(const PlaceDetailsRequested()),
        ),
        BlocProvider<PlaceRatingBloc>(
          create: (_) => locator<PlaceRatingBloc>(param1: placeId),
        ),
      ],
      child: PlaceDetailsView(
        preview: preview,
        highlightOfferId: highlightOfferId,
      ),
    );
  }
}

class PlaceDetailsView extends StatefulWidget {
  final Place? preview;
  final int? highlightOfferId;

  const PlaceDetailsView({super.key, this.preview, this.highlightOfferId});

  @override
  State<PlaceDetailsView> createState() => _PlaceDetailsViewState();
}

class _PlaceDetailsViewState extends State<PlaceDetailsView> {
  final _highlightKey = GlobalKey();
  bool _scrolledToOffer = false;

  void _scrollToOffer() {
    if (_scrolledToOffer || widget.highlightOfferId == null) return;
    _scrolledToOffer = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _highlightKey.currentContext;
      if (target != null) {
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic,
          alignment: 0.1,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PlaceDetailsBloc, PlaceDetailsState>(
      listenWhen: (previous, current) =>
          current.status.isSuccess && !previous.status.isSuccess,
      listener: (context, state) {
        final place = state.place;
        if (place != null) {
          context.read<PlaceRatingBloc>().add(PlaceRatingSynced(place));
        }
        _scrollToOffer();
      },
      builder: (context, state) {
        final loaded = state.place;

        if (state.status.isFailure && loaded == null) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(
              child: state.notFound
                  ? Padding(
                      padding: AppSpacing.screen,
                      child: HelperText(
                        context.s.placeNotFound,
                        center: true,
                      ),
                    )
                  : ErrorScreen(
                      onRetry: () => context
                          .read<PlaceDetailsBloc>()
                          .add(const PlaceDetailsRequested()),
                    ),
            ),
          );
        }

        final loading = loaded == null;
        final place = loaded ?? widget.preview ?? SkeletonData.place();
        // The preview from a list has no offers: show stand-ins while loading.
        final offers = loading ? SkeletonData.offers(2) : place.offers;

        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: RefreshIndicator(
              onRefresh: () async {
                final bloc = context.read<PlaceDetailsBloc>()
                  ..add(const PlaceDetailsRequested());
                await bloc.stream.firstWhere((s) => !s.status.isInProgress);
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: AppSpacing.screen,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Header(place: place, loading: loading),
                    SizedBox(height: AppSpacing.md),
                    AppSkeleton(
                      enabled: loading,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          PlaceGallery(
                            images: place.images,
                            icon: PlaceCategory.icon(place.category),
                          ),
                          SizedBox(height: AppSpacing.md),
                          PlaceInfoCard(place: place),
                          SizedBox(height: AppSpacing.lg),
                          SectionHeader(title: context.s.description),
                          SizedBox(height: AppSpacing.xs),
                          Text(
                            place.descriptionFor(
                                arabic: context.s.isArabic),
                            style: TextStyle(
                              color: context.appColors.onScreen,
                              fontSize: 14.h,
                              height: 1.6,
                            ),
                          ),
                          if (place.highlights.isNotEmpty) ...[
                            SizedBox(height: AppSpacing.xl),
                            SectionHeader(title: context.s.highlights),
                            SizedBox(height: AppSpacing.xs),
                            _Highlights(place.highlightsFor(
                                arabic: context.s.isArabic)),
                          ],
                          SizedBox(height: AppSpacing.xl),
                          SectionHeader(title: context.s.ratings),
                          SizedBox(height: AppSpacing.xs),
                          const PlaceRatingCard(),
                          SizedBox(height: AppSpacing.xl),
                          PlaceOffersSection(
                            offers: offers,
                            highlightOfferId:
                                loading ? null : widget.highlightOfferId,
                            highlightKey: _highlightKey,
                          ),
                          SizedBox(height: AppSpacing.lg),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          bottomNavigationBar: _CallBar(place: place, loading: loading),
        );
      },
    );
  }
}

/// What not to miss, one gold star each.
class _Highlights extends StatelessWidget {
  final List<String> items;

  const _Highlights(this.items);

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Column(
      spacing: AppSpacing.xs,
      children: [
        for (final item in items)
          Row(
            children: [
              Icon(Icons.auto_awesome_rounded, size: 16.h, color: colors.accent),
              SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  item,
                  style: TextStyle(color: colors.onScreen, fontSize: 14.h),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

/// Back, the place's name and the heart (or nothing for guests: the heart
/// needs an account).
class _Header extends StatelessWidget {
  final Place place;
  final bool loading;

  const _Header({required this.place, required this.loading});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Row(
      children: [
        IconButton(
          onPressed: () => Navigator.maybePop(context),
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: Icon(
            Icons.arrow_back_rounded,
            color: colors.onScreen,
            size: 24.h,
          ),
        ),
        SizedBox(width: AppSpacing.xxs),
        Expanded(
          child: AppSkeleton(
            enabled: loading,
            child: Text(
              place.nameFor(arabic: context.s.isArabic),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: colors.onScreen,
                fontSize: 20.h,
                fontWeight: FontWeight.w700,
                height: 1.3,
              ),
            ),
          ),
        ),
        if (!loading)
          BlocBuilder<AppBloc, AppState>(
            builder: (context, auth) => auth is IsLoggedIn
                ? FavoriteButton(place: place, color: colors.onScreen)
                : const SizedBox.shrink(),
          ),
      ],
    );
  }
}

/// Call (only when the place has a number) and Directions, pinned to the
/// bottom above the system bar, with one helper line under them.
class _CallBar extends StatelessWidget {
  final Place place;
  final bool loading;

  const _CallBar({required this.place, required this.loading});

  String _helper(BuildContext context) {
    final s = context.s;
    if (place.hasPhone) {
      return s.callPlaceHelp(place.type);
    }
    return place.hasLocation ? s.directionsHelp : s.noLocationHelp;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Container(
      decoration: BoxDecoration(
        color: colors.screen,
        border: Border(top: BorderSide(color: colors.divider)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.sm,
          ),
          child: AppSkeleton(
            enabled: loading,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    if (place.hasPhone) ...[
                      Expanded(flex: 3, child: CallPlaceButton(place: place)),
                      SizedBox(width: AppSpacing.sm),
                    ],
                    Expanded(
                      flex: 2,
                      child: DirectionsButton(
                        place: place,
                        primary: !place.hasPhone,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: AppSpacing.xs),
                HelperText(_helper(context)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
