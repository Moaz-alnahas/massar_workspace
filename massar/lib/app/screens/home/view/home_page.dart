import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:massar/app/core/widget/app_skeleton.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/widget/error_screen.dart';
import 'package:massar/app/core/widget/language_sheet.dart';
import 'package:massar/app/screens/home/bloc/home_page_bloc.dart';
import 'package:massar/app/screens/home/bloc/home_page_event.dart';
import 'package:massar/app/screens/home/bloc/home_page_state.dart';
import 'package:massar/app/screens/home/widget/home_page_widget.dart';
import 'package:massar/app/screens/home/widget/top_rated_section.dart';
import 'package:massar/app/screens/home/widget/who_we_are_section.dart';

/// The Home tab: cities and offers from the API. Its bloc is created in
/// `main.dart` so the data survives switching tabs.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) => const HomePageView();
}

class HomePageView extends StatelessWidget {
  const HomePageView({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Scaffold(
      body: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        slivers: [
          SliverAppBar(
            backgroundColor: colors.screen,
            surfaceTintColor: Colors.transparent,
            floating: true,
            snap: true,
            title: Row(
              children: [
                Image.asset(
                  'assets/images/logo_mark.png',
                  height: 26,
                  color: colors.onScreen,
                  excludeFromSemantics: true,
                ),
                SizedBox(width: AppSpacing.xs),
                Text(
                  context.s.appName,
                  style: TextStyle(
                    color: colors.onScreen,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: context.s.notifications,
                onPressed: () => _showNotifications(context),
                icon: const Icon(Icons.notifications_none_rounded),
              ),
              IconButton(
                tooltip: context.s.changeLanguage,
                onPressed: () => showLanguageSheet(context),
                icon: const Icon(Icons.language_rounded),
              ),
              SizedBox(width: AppSpacing.xs),
            ],
          ),
          CupertinoSliverRefreshControl(
            onRefresh: () async {
              final bloc = context.read<HomePageBloc>()
                ..add(const LoadOffersEvent());
              await bloc.stream.firstWhere((s) => !s.status.isInProgress);
            },
          ),
          BlocBuilder<HomePageBloc, HomePageState>(
            builder: (context, state) {
              if (state.status == NetworkStatus.inProgress) {
                // The same sections as below, filled with stand-in data and
                // drawn as shimmering bones.
                return SliverToBoxAdapter(
                  child: AppSkeleton(
                    child: _HomeSections(
                      provinces: SkeletonData.provinces(12),
                      offers: SkeletonData.offers(2),
                      topRestaurants: SkeletonData.places(3),
                    ),
                  ),
                );
              } else if (state.status == NetworkStatus.failure) {
                return SliverFillRemaining(
                  hasScrollBody: false,
                  child: ErrorScreen(
                    onRetry: () => context
                        .read<HomePageBloc>()
                        .add(const LoadOffersEvent()),
                  ),
                );
              }
              return const SliverToBoxAdapter(child: _HomeSections());
            },
          ),
        ],
      ),
    );
  }
}

/// Cities, offers, top rated restaurants, then "Who we are".
/// With the lists given it shows those (the loading skeleton); otherwise
/// what the bloc loaded.
class _HomeSections extends StatelessWidget {
  final List<ProvinceData>? provinces;
  final List<OfferData>? offers;
  final List<Place>? topRestaurants;

  const _HomeSections({
    this.provinces,
    this.offers,
    this.topRestaurants,
  });

  @override
  Widget build(BuildContext context) {
    final state = context.watch<HomePageBloc>().state;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: AppSpacing.md),
        Provinces(provinces: provinces),
        SizedBox(height: AppSpacing.xl),
        Offers(offers: offers),
        SizedBox(height: AppSpacing.xl),
        TopRatedSection(
          key: const ValueKey('top_restaurants'),
          title: context.s.topRatedRestaurants,
          places: topRestaurants ?? state.topRestaurants,
        ),
        const WhoWeAreSection(),
        SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}

/// The app has no notifications yet, so the bell says so.
void _showNotifications(BuildContext context) {
  final colors = context.appColors;
  final s = context.s;

  showModalBottomSheet<void>(
    context: context,
    builder: (_) => Material(
      color: colors.card,
      borderRadius: BorderRadius.vertical(top: Radius.circular(24.h)),
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.xxl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.sm,
            children: [
              Icon(
                Icons.notifications_none_rounded,
                size: 40.h,
                color: colors.accent,
              ),
              Center(
                child: Text(
                  s.noNotifications,
                  style: TextStyle(color: colors.onCard, fontSize: 15.h),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
