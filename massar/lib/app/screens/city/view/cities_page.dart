import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/di.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/widget/app_skeleton.dart';
import 'package:massar/app/core/widget/error_screen.dart';
import 'package:massar/app/core/widget/gold_chip.dart';
import 'package:massar/app/core/widget/helper_text.dart';
import 'package:massar/app/core/widget/heritage_art.dart';
import 'package:massar/app/core/widget/place_list_card.dart';
import 'package:massar/app/screens/city/bloc/cities_bloc.dart';
import 'package:massar/app/screens/city/bloc/cities_event.dart';
import 'package:massar/app/screens/city/bloc/cities_state.dart';
import 'package:massar/app/screens/city_places/bloc/city_places_bloc.dart';
import 'package:massar/app/screens/city_places/bloc/city_places_event.dart';
import 'package:massar/app/screens/city_places/bloc/city_places_state.dart';
import 'package:massar/app/screens/map/view/places_map_screen.dart';

/// A governorate: its banner, a search box, the category chips and every
/// place, 20 more each time the user nears the end of the list.
class CitiesScreen extends StatelessWidget {
  final int id;
  const CitiesScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<CitiesBloc>(
          create: (_) =>
              locator<CitiesBloc>()..add(LoadProvinceDetailsEvent(id)),
        ),
        BlocProvider<CityPlacesBloc>(
          create: (_) => locator<CityPlacesBloc>(param1: id)
            ..add(const CityPlacesStarted()),
        ),
      ],
      child: _CityView(id: id),
    );
  }
}

class _CityView extends StatefulWidget {
  final int id;

  const _CityView({required this.id});

  @override
  State<_CityView> createState() => _CityViewState();
}

class _CityViewState extends State<_CityView> {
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
    final position = _scroll.position;
    if (position.pixels < position.maxScrollExtent - 400) return;
    final bloc = context.read<CityPlacesBloc>();
    if (!bloc.state.loadMoreFailed) {
      bloc.add(const CityPlacesNextPageRequested());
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

  void _retry() {
    context.read<CitiesBloc>().add(LoadProvinceDetailsEvent(widget.id));
    context.read<CityPlacesBloc>().add(const CityPlacesStarted());
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;

    return BlocBuilder<CitiesBloc, CitiesState>(
      builder: (context, cityState) {
        final city = cityState.citiesData;

        if (city == null && cityState.status.isFailure) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(child: ErrorScreen(onRetry: _retry)),
          );
        }

        final loading = city == null;
        final shown = city ?? SkeletonData.province();
        final name = shown.nameFor(arabic: s.isArabic);

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 0,
            leading: IconButton(
              onPressed: () => Navigator.maybePop(context),
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              icon: const Icon(Icons.arrow_back_rounded),
            ),
            title: AppSkeleton(
              enabled: loading,
              child: Text(
                name,
                style: TextStyle(fontSize: 21.h, fontWeight: FontWeight.w700),
              ),
            ),
            actions: [
              if (!loading && shown.places.any((p) => p.hasLocation))
                IconButton(
                  key: const ValueKey('city_map'),
                  tooltip: s.showOnMap,
                  onPressed: () => PlacesMapScreen.open(
                    context,
                    title: name,
                    places: shown.places,
                  ),
                  icon: const Icon(Icons.map_outlined),
                ),
              SizedBox(width: AppSpacing.xs),
            ],
          ),
          body: SafeArea(
            top: false,
            child: BlocConsumer<CityPlacesBloc, CityPlacesState>(
              listenWhen: (a, b) => !a.loadMoreFailed && b.loadMoreFailed,
              listener: (context, _) => ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(content: Text(s.couldNotLoadMore))),
              builder: (context, state) => CustomScrollView(
                controller: _scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(height: AppSpacing.xs),
                        Padding(
                          padding: AppSpacing.screenH,
                          child: AppSkeleton(
                            enabled: loading,
                            child: _CityBanner(city: shown),
                          ),
                        ),
                        SizedBox(height: AppSpacing.md),
                        Padding(
                          padding: AppSpacing.screenH,
                          child: _SearchField(
                            hint: loading ? '' : s.searchInCity(name),
                            controller: _search,
                            onChanged: _onSearch,
                          ),
                        ),
                        SizedBox(height: AppSpacing.lg),
                        SectionHeader(
                          title: s.placeCategories,
                          padding: AppSpacing.screenH,
                        ),
                        SizedBox(height: AppSpacing.xs),
                        CategoryChips(
                          selected: state.category,
                          onSelected: (category) => context
                              .read<CityPlacesBloc>()
                              .add(CityPlacesCategoryChanged(category)),
                        ),
                        SizedBox(height: AppSpacing.lg),
                        AppSkeleton(
                          enabled: loading,
                          child: SectionHeader(
                            title: s.placesIn(
                              name,
                              state.status.isSuccess
                                  ? state.total
                                  : shown.placesCount,
                            ),
                            padding: AppSpacing.screenH,
                          ),
                        ),
                        SizedBox(height: AppSpacing.sm),
                      ],
                    ),
                  ),
                  ..._places(context, state),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _places(BuildContext context, CityPlacesState state) {
    final s = context.s;

    if (state.status.isFailure) {
      return [SliverToBoxAdapter(child: ErrorScreen(onRetry: _retry))];
    }

    if (!state.status.isSuccess) {
      return [
        SliverPadding(
          padding: AppSpacing.screenH,
          sliver: SliverToBoxAdapter(
            child: AppSkeleton(
              child: Column(
                spacing: AppSpacing.sm,
                children: [
                  for (final place in SkeletonData.places(4))
                    PlaceListCard(place: place, enabled: false),
                ],
              ),
            ),
          ),
        ),
      ];
    }

    if (state.places.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: Padding(
            padding: AppSpacing.screen,
            child: HelperText(
              state.query.isEmpty ? s.noPlacesForFilter : s.noResults,
              icon: Icons.search_off_rounded,
            ),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: AppSpacing.screenH,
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

/// The name ("دمشق • DAMASCUS" in Arabic, "DAMASCUS" in English), the city's one-line story and what is inside, over the
/// gold arcade.
class _CityBanner extends StatelessWidget {
  final ProvinceData city;

  const _CityBanner({required this.city});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final s = context.s;
    final english = city.nameEn?.toUpperCase();
    final names = [
      if (s.isArabic || english == null) city.name,
      if (english != null) english,
    ];

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(18.h),
        border: Border.all(color: colors.accent.withValues(alpha: 0.55)),
      ),
      child: Stack(
        children: [
          PositionedDirectional(
            top: 0,
            bottom: 0,
            end: 0,
            width: 170.h,
            child: CustomPaint(
              painter: HeritagePainter(colors.accent.withValues(alpha: 0.22)),
            ),
          ),
          Padding(
            padding: EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GoldTag(names.join(' • ')),
                SizedBox(height: AppSpacing.xs),
                Text(
                  city.descriptionFor(arabic: s.isArabic),
                  style: TextStyle(
                    color: colors.onCard,
                    fontSize: 18.h,
                    height: 1.35,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: AppSpacing.xxs),
                Text(
                  s.cityHeroHelp,
                  style: TextStyle(color: colors.accent, fontSize: 12.5.h),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  final String hint;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  const _SearchField({
    required this.hint,
    required this.controller,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(14.h),
          borderSide: BorderSide(color: color),
        );

    return TextField(
      key: const ValueKey('city_places_search'),
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: TextStyle(color: colors.onCard, fontSize: 14.h),
      decoration: InputDecoration(
        hintText: hint,
        hintMaxLines: 1,
        hintStyle: TextStyle(color: colors.muted, fontSize: 13.h),
        prefixIcon: Icon(Icons.search_rounded, color: colors.muted),
        filled: true,
        fillColor: colors.card,
        contentPadding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
        enabledBorder: border(colors.divider),
        focusedBorder: border(colors.accent),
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
    if (!state.hasMore) return const SizedBox.shrink();
    return TextButton.icon(
      onPressed: () => context
          .read<CityPlacesBloc>()
          .add(const CityPlacesNextPageRequested()),
      icon: Icon(state.loadMoreFailed
          ? Icons.refresh_rounded
          : Icons.expand_more_rounded),
      label:
          Text(state.loadMoreFailed ? context.s.tryAgain : context.s.loadMore),
    );
  }
}
