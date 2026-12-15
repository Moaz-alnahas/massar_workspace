import 'package:flutter/cupertino.dart';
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
import 'package:massar/app/core/widget/app_skeleton.dart';
import 'package:massar/app/core/widget/error_screen.dart';
import 'package:massar/app/core/widget/login_btn.dart';
import 'package:massar/app/core/widget/user_avatar.dart';
import 'package:massar/app/screens/home/bloc/home_page_bloc.dart';
import 'package:massar/app/screens/home/bloc/home_page_event.dart';
import 'package:massar/app/screens/home/bloc/home_page_state.dart';
import 'package:massar/app/screens/home/widget/home_page_widget.dart';
import 'package:massar/app/screens/home/widget/top_rated_section.dart';
import 'package:massar/app/screens/home/widget/who_we_are_section.dart';
import 'package:massar/app/screens/main/view/main_screen.dart';
import 'package:massar/app/screens/profile/bloc/profile_bloc.dart';
import 'package:massar/app/screens/profile/bloc/profile_event.dart';
import 'package:massar/app/screens/profile/bloc/profile_state.dart';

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
            title: Text(
              context.s.appName,
              style: TextStyle(
                color: colors.onScreen,
                fontWeight: FontWeight.w700,
              ),
            ),
            actions: [
              BlocBuilder<AppBloc, AppState>(
                builder: (context, state) {
                  if (state is IsLoggedIn) {
                    // Opens the Profile tab (it used to log the user out).
                    return Padding(
                      padding: EdgeInsetsDirectional.only(end: AppSpacing.sm),
                      child: Tooltip(
                        message: context.s.navProfile,
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => MainScreen.of(context)
                              ?.selectTab(MainScreen.profileTab),
                          child: const _HomeAvatar(),
                        ),
                      ),
                    );
                  }

                  return Padding(
                    padding: EdgeInsetsDirectional.only(end: AppSpacing.sm),
                    child: const LoginBtn(),
                  );
                },
              ),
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
                      provinces: SkeletonData.provinces(6),
                      offers: SkeletonData.offers(2),
                      topRestaurants: SkeletonData.places(3),
                      topHotels: SkeletonData.places(3),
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

/// Cities, offers, top rated restaurants and hotels, then "Who we are".
/// With the lists given it shows those (the loading skeleton); otherwise
/// what the bloc loaded.
class _HomeSections extends StatelessWidget {
  final List<ProvinceData>? provinces;
  final List<OfferData>? offers;
  final List<Place>? topRestaurants;
  final List<Place>? topHotels;

  const _HomeSections({
    this.provinces,
    this.offers,
    this.topRestaurants,
    this.topHotels,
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
          icon: Icons.restaurant_rounded,
          places: topRestaurants ?? state.topRestaurants,
        ),
        TopRatedSection(
          key: const ValueKey('top_hotels'),
          title: context.s.topRatedHotels,
          icon: Icons.hotel_rounded,
          places: topHotels ?? state.topHotels,
        ),
        const WhoWeAreSection(),
        SizedBox(height: AppSpacing.lg),
      ],
    );
  }
}

/// The signed-in user's own photo or initial, read from the saved account.
class _HomeAvatar extends StatelessWidget {
  const _HomeAvatar();

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ProfileBloc>(
      create: (_) => locator<ProfileBloc>()..add(const ProfileLoadedEvent()),
      child: BlocBuilder<ProfileBloc, ProfileState>(
        builder: (context, profile) => UserAvatar(
          photo: profile.imageUrl,
          initial: profile.initial,
          radius: 18,
        ),
      ),
    );
  }
}
