import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/bloc/app_bloc.dart';
import 'package:massar/app/core/bloc/app_state.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/widget/app_skeleton.dart';
import 'package:massar/app/core/widget/error_screen.dart';
import 'package:massar/app/screens/favorites/bloc/favorites_bloc.dart';
import 'package:massar/app/screens/favorites/bloc/favorites_event.dart';
import 'package:massar/app/screens/favorites/bloc/favorites_state.dart';
import 'package:massar/app/screens/favorites/widget/favorite_place_card.dart';
import 'package:massar/app/core/widget/helper_text.dart';
import 'package:massar/app/core/widget/login_btn.dart';

/// The Favorites tab: every place the user saved, from the backend.
/// It reloads each time the tab is opened; pull down to reload too.
class FavoritePage extends StatefulWidget {
  const FavoritePage({super.key});

  @override
  State<FavoritePage> createState() => _FavoritePageState();
}

class _FavoritePageState extends State<FavoritePage> {
  @override
  void initState() {
    super.initState();
    if (context.read<AppBloc>().state is IsLoggedIn) {
      context.read<FavoritesBloc>().add(const FavoritesRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<AppBloc, AppState>(
          builder: (context, authState) {
            if (authState is! IsLoggedIn) return const _LoginPrompt();
            return const _FavoritesList();
          },
        ),
      ),
    );
  }
}

class _LoginPrompt extends StatelessWidget {
  const _LoginPrompt();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: AppSpacing.sm,
        children: [
          Icon(
            Icons.favorite_border_rounded,
            size: 48,
            color: context.appColors.muted,
          ),
          Padding(
            padding: AppSpacing.screenH,
            child: Text(
              context.s.loginToFavorite,
              textAlign: TextAlign.center,
              style: TextStyle(color: context.appColors.onScreen),
            ),
          ),
          const LoginBtn(),
        ],
      ),
    );
  }
}

class _FavoritesList extends StatelessWidget {
  const _FavoritesList();

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return BlocBuilder<FavoritesBloc, FavoritesState>(
      builder: (context, state) {
        final places = state.places;

        // First load: nothing to show yet.
        if (places.isEmpty &&
            (state.status.isInitial || state.status.isInProgress)) {
          return AppSkeleton(
            child: _PlacesListView(places: SkeletonData.places(6)),
          );
        }

        if (places.isEmpty && state.status.isFailure) {
          return Center(
            child: ErrorScreen(
              onRetry: () =>
                  context.read<FavoritesBloc>().add(const FavoritesRequested()),
            ),
          );
        }

        Future<void> refresh() async {
          final bloc = context.read<FavoritesBloc>()
            ..add(const FavoritesRequested());
          await bloc.stream.firstWhere((s) => !s.status.isInProgress);
        }

        if (places.isEmpty) {
          return RefreshIndicator(
            onRefresh: refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(height: 250.h),
                Icon(Icons.favorite_border, size: 48, color: colors.muted),
                SizedBox(height: AppSpacing.sm),
                Padding(
                  padding: AppSpacing.screenH,
                  child: Text(
                    context.s.needFavorite,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colors.onScreen, height: 1.5),
                  ),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: refresh,
          child: _PlacesListView(places: places),
        );
      },
    );
  }
}

/// The "Favorites" title and one card per place.
class _PlacesListView extends StatelessWidget {
  final List<Place> places;

  const _PlacesListView({required this.places});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppSpacing.screen,
      itemCount: places.length + 1,
      separatorBuilder: (_, __) => SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        if (index == 0) {
          return SectionHeader(
            title: context.s.navFavorite,
            helper: context.s.favoritesHelp,
          );
        }
        final place = places[index - 1];
        return FavoritePlaceCard(key: ValueKey(place.id), place: place);
      },
    );
  }
}
