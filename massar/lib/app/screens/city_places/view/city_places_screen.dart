import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/di.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/widget/app_skeleton.dart';
import 'package:massar/app/core/widget/curtain_slide_route.dart';
import 'package:massar/app/core/widget/error_screen.dart';
import 'package:massar/app/core/widget/helper_text.dart';
import 'package:massar/app/core/widget/place_list_card.dart';
import 'package:massar/app/screens/city_places/bloc/city_places_bloc.dart';
import 'package:massar/app/screens/city_places/bloc/city_places_event.dart';
import 'package:massar/app/screens/city_places/bloc/city_places_state.dart';

/// Every restaurant and hotel of a city ("Show more" on the city page):
/// All / Restaurants / Hotels chips, a search box, and the list loading
/// 20 more places each time the user nears its end.
class CityPlacesScreen extends StatelessWidget {
  final int provinceId;

  /// The city's name in the app's language (for the title).
  final String cityName;

  /// Opens on this filter: null (all), `restaurant` or `hotel`.
  final String? initialType;

  const CityPlacesScreen({
    super.key,
    required this.provinceId,
    required this.cityName,
    this.initialType,
  });

  static Future<void> open(
    BuildContext context, {
    required int provinceId,
    required String cityName,
    String? initialType,
  }) =>
      Navigator.of(context).push(CurtainSlideRoute(
        page: CityPlacesScreen(
          provinceId: provinceId,
          cityName: cityName,
          initialType: initialType,
        ),
      ));

  @override
  Widget build(BuildContext context) {
    return BlocProvider<CityPlacesBloc>(
      create: (_) => locator<CityPlacesBloc>(
        param1: provinceId,
        param2: initialType,
      )..add(const CityPlacesStarted()),
      child: _CityPlacesView(cityName: cityName),
    );
  }
}

class _CityPlacesView extends StatefulWidget {
  final String cityName;

  const _CityPlacesView({required this.cityName});

  @override
  State<_CityPlacesView> createState() => _CityPlacesViewState();
}

class _CityPlacesViewState extends State<_CityPlacesView> {
  final _scroll = ScrollController();
  final _search = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final position = _scroll.position;
    if (position.pixels >= position.maxScrollExtent - 400) {
      final bloc = context.read<CityPlacesBloc>();
      if (!bloc.state.loadMoreFailed) {
        bloc.add(const CityPlacesNextPageRequested());
      }
    }
  }

  void _onSearch(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) {
        context.read<CityPlacesBloc>().add(CityPlacesQueryChanged(text));
      }
    });
  }

  void _setType(String? type) {
    if (_scroll.hasClients) _scroll.jumpTo(0);
    context.read<CityPlacesBloc>().add(CityPlacesTypeChanged(type));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final s = context.s;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: colors.screen,
        surfaceTintColor: Colors.transparent,
        title: Text(
          s.placesIn(widget.cityName),
          style: TextStyle(
            color: colors.onScreen,
            fontWeight: FontWeight.w700,
          ),
        ),
        iconTheme: IconThemeData(color: colors.onScreen),
      ),
      body: BlocConsumer<CityPlacesBloc, CityPlacesState>(
        listenWhen: (a, b) =>
            !a.loadMoreFailed && b.loadMoreFailed && b.places.isNotEmpty,
        listener: (context, state) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(s.couldNotLoadMore)));
        },
        builder: (context, state) {
          return CustomScrollView(
            controller: _scroll,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xs,
                    AppSpacing.lg,
                    AppSpacing.sm,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      HelperText(s.allPlacesHelp(widget.cityName)),
                      SizedBox(height: AppSpacing.sm),
                      TextField(
                        key: const ValueKey('city_places_search'),
                        controller: _search,
                        onChanged: _onSearch,
                        textInputAction: TextInputAction.search,
                        style: TextStyle(color: colors.onField),
                        decoration: InputDecoration(
                          hintText: s.searchInCity,
                          hintStyle: TextStyle(color: colors.muted),
                          prefixIcon: Icon(Icons.search, color: colors.muted),
                          filled: true,
                          fillColor: colors.field,
                          contentPadding:
                              EdgeInsets.symmetric(vertical: AppSpacing.xs),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14.h),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      SizedBox(height: AppSpacing.sm),
                      _TypeChips(state: state, onSelected: _setType),
                    ],
                  ),
                ),
              ),
              ..._content(context, state),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _content(BuildContext context, CityPlacesState state) {
    final s = context.s;
    final pad = EdgeInsets.symmetric(horizontal: AppSpacing.lg);

    if (state.status.isFailure) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: ErrorScreen(
            onRetry: () =>
                context.read<CityPlacesBloc>().add(const CityPlacesStarted()),
          ),
        ),
      ];
    }

    if (!state.status.isSuccess) {
      // First page loading: stand-in cards drawn as bones.
      return [
        SliverPadding(
          padding: pad,
          sliver: SliverToBoxAdapter(
            child: AppSkeleton(
              child: Column(
                children: [
                  for (final place in SkeletonData.places(6))
                    Padding(
                      padding: EdgeInsets.only(bottom: AppSpacing.sm),
                      child: PlaceListCard(place: place, enabled: false),
                    ),
                ],
              ),
            ),
          ),
        ),
      ];
    }

    if (state.places.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: AppSpacing.screen,
            child: Center(
              child: HelperText(
                state.query.isEmpty ? s.noPlacesForFilter : s.noResults,
                icon: Icons.search_off_rounded,
              ),
            ),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: pad,
        sliver: SliverList.separated(
          itemCount: state.places.length,
          separatorBuilder: (_, __) => SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, i) => PlaceListCard(
            key: ValueKey('city_place_${state.places[i].id}'),
            place: state.places[i],
          ),
        ),
      ),
      SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: Center(child: _Footer(state: state)),
        ),
      ),
    ];
  }
}

/// All / Restaurants / Hotels, each with its count.
class _TypeChips extends StatelessWidget {
  final CityPlacesState state;
  final ValueChanged<String?> onSelected;

  const _TypeChips({required this.state, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final colors = context.appColors;

    String label(String text, String key) {
      final n = state.counts[key];
      return n == null ? text : s.filterCount(text, n);
    }

    final chips = <(String?, String, IconData)>[
      (null, label(s.all, 'all'), Icons.apps_rounded),
      ('restaurant', label(s.restaurants, 'restaurant'), Icons.restaurant_rounded),
      ('hotel', label(s.hotels, 'hotel'), Icons.hotel_rounded),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (type, text, icon) in chips)
            Padding(
              padding: EdgeInsetsDirectional.only(end: AppSpacing.xs),
              child: ChoiceChip(
                key: ValueKey('chip_${type ?? 'all'}'),
                selected: state.type == type,
                onSelected: (_) => onSelected(type),
                avatar: Icon(
                  icon,
                  size: 16.h,
                  color: state.type == type ? colors.onButton : colors.muted,
                ),
                showCheckmark: false,
                label: Text(text),
                labelStyle: TextStyle(
                  color: state.type == type ? colors.onButton : colors.onCard,
                  fontWeight: FontWeight.w600,
                ),
                selectedColor: colors.accent,
                backgroundColor: colors.card,
                side: BorderSide(
                  color: state.type == type ? colors.accent : colors.divider,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Under the list: a spinner while the next page loads, "Try again" when it
/// failed, nothing once everything is shown.
class _Footer extends StatelessWidget {
  final CityPlacesState state;

  const _Footer({required this.state});

  @override
  Widget build(BuildContext context) {
    if (state.loadingMore) {
      return SizedBox(
        width: 24.h,
        height: 24.h,
        child: const CircularProgressIndicator(strokeWidth: 2.5),
      );
    }
    if (state.loadMoreFailed) {
      return TextButton.icon(
        onPressed: () => context
            .read<CityPlacesBloc>()
            .add(const CityPlacesNextPageRequested()),
        icon: const Icon(Icons.refresh_rounded),
        label: Text(context.s.tryAgain),
      );
    }
    if (state.hasMore) {
      // Shown only for a moment: scrolling here requests the next page.
      return TextButton(
        onPressed: () => context
            .read<CityPlacesBloc>()
            .add(const CityPlacesNextPageRequested()),
        child: Text(context.s.loadMore),
      );
    }
    return Text(
      context.s.resultsCount(state.total),
      style: TextStyle(color: context.appColors.muted, fontSize: 12.h),
    );
  }
}
