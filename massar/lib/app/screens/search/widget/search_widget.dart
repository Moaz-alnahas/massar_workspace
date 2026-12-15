import 'package:flutter/material.dart';
import 'package:massar/app/core/widget/place_phone_line.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/network/local_host.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/screens/search/bloc/search_bloc.dart';
import 'package:massar/app/screens/search/bloc/search_event.dart';
import 'package:massar/app/screens/search/bloc/search_state.dart';
import 'package:massar/app/screens/search/core/search_model.dart';
import 'package:massar/app/core/widget/app_skeleton.dart';
import 'package:massar/app/core/widget/price_tag.dart';
import 'package:massar/app/core/widget/helper_text.dart';
import 'package:massar/app/screens/place_details/view/place_details_screen.dart';
import 'package:massar/app/core/widget/custom_text_input.dart';

// ============================================================
// SEARCH BOX
// ============================================================

class SearchBox extends StatelessWidget {
  final TextEditingController controller;

  const SearchBox({super.key, required this.controller});

  void _submit(BuildContext context) {
    FocusScope.of(context).unfocus();
    final bloc = context.read<SearchBloc>();
    bloc.add(
      SearchSubmittedEvent(bloc.state.filters.withQuery(controller.text)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Row(
        children: [
          Expanded(
            child: CustomTextInput(
              hint: context.s.searchPlaces,
              controller: controller,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _submit(context),
            ),
          ),
          SizedBox(width: AppSpacing.sm),
          _SearchIconButton(onPressed: () => _submit(context)),
        ],
      ),
    );
  }
}

class _SearchIconButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _SearchIconButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(16.h);

    return SizedBox(
      width: 56.h,
      height: 56.h,
      child: Material(
        color: context.appColors.field,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onPressed,
          child: Icon(Icons.search, color: context.appColors.onField),
        ),
      ),
    );
  }
}

// ============================================================
// FILTERS (type / city / sort)
// ============================================================

class _SortOption {
  final String Function(AppStrings) label;
  final String sortBy;
  final String sortOrder;

  const _SortOption(this.label, this.sortBy, this.sortOrder);

  String get key => '$sortBy:$sortOrder';
}

final List<_SortOption> _sortOptions = [
  _SortOption((s) => s.sortTopRated, 'rating', 'desc'),
  _SortOption((s) => s.sortPriceLow, 'price', 'asc'),
  _SortOption((s) => s.sortPriceHigh, 'price', 'desc'),
  _SortOption((s) => s.sortName, 'name', 'asc'),
  _SortOption((s) => s.sortNewest, 'created_at', 'desc'),
];

class SearchFilterBar extends StatelessWidget {
  final TextEditingController controller;

  const SearchFilterBar({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SearchBloc, SearchState>(
      buildWhen: (previous, current) =>
          previous.filters != current.filters ||
          previous.provinces != current.provinces,
      builder: (context, state) {
        final filters = state.filters;

        // The text typed but not submitted yet is applied too, so tapping a
        // filter never silently discards what the user wrote.
        void apply(SearchFilters Function(SearchFilters) change) {
          FocusScope.of(context).unfocus();
          context.read<SearchBloc>().add(
                SearchSubmittedEvent(
                  change(filters.withQuery(controller.text)),
                ),
              );
        }

        return Padding(
          padding: EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          child: Column(
            children: [
              HelperText(context.s.searchHelp),
              SizedBox(height: AppSpacing.sm),
              // Wrap (not Row) so the chips drop to a second line on narrow
              // screens or large text sizes instead of overflowing.
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    _TypeChip(
                      label: context.s.all,
                      selected: filters.type == null,
                      onTap: () => apply((f) => f.withType(null)),
                    ),
                    _TypeChip(
                      label: context.s.restaurants,
                      selected: filters.type == 'restaurant',
                      onTap: () => apply((f) => f.withType('restaurant')),
                    ),
                    _TypeChip(
                      label: context.s.hotels,
                      selected: filters.type == 'hotel',
                      onTap: () => apply((f) => f.withType('hotel')),
                    ),
                  ],
                ),
              ),
              SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: _FilterDropdown<int?>(
                      value: filters.provinceId,
                      items: [
                        DropdownMenuItem<int?>(
                          value: null,
                          child: Text(context.s.allCities),
                        ),
                        ...state.provinces.map(
                          (province) => DropdownMenuItem<int?>(
                            value: province.id,
                            child: Text(
                              province.nameFor(arabic: context.s.isArabic),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                      onChanged: (id) => apply((f) => f.withProvince(id)),
                    ),
                  ),
                  SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _FilterDropdown<String>(
                      value: '${filters.sortBy}:${filters.sortOrder}',
                      items: _sortOptions
                          .map(
                            (option) => DropdownMenuItem<String>(
                              value: option.key,
                              child: Text(
                                option.label(context.s),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (key) {
                        final option = _sortOptions.firstWhere(
                          (o) => o.key == key,
                          orElse: () => _sortOptions.first,
                        );
                        apply(
                            (f) => f.withSort(option.sortBy, option.sortOrder));
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TypeChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TypeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: selected ? context.appColors.onScreen : context.appColors.card,
          borderRadius: BorderRadius.circular(20.h),
        ),
        child: Text(
          label,
          style: TextStyle(
            color:
                selected ? context.appColors.screen : context.appColors.onCard,
            fontSize: 13.h,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _FilterDropdown<T> extends StatelessWidget {
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  const _FilterDropdown({
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      decoration: BoxDecoration(
        color: context.appColors.card,
        borderRadius: BorderRadius.circular(12.h),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          isExpanded: true,
          value: value,
          dropdownColor: context.appColors.card,
          iconEnabledColor: context.appColors.onCard,
          // Built from the theme's text style: a bare TextStyle would drop the
          // app font, which is the one that has the Arabic letters.
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(color: context.appColors.onCard, fontSize: 13.h),
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }
}

// ============================================================
// RESULTS
// ============================================================

class SearchResults extends StatelessWidget {
  const SearchResults({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SearchBloc, SearchState>(
      builder: (context, state) {
        if (state.places.isEmpty) {
          return Center(
            child: Text(
              context.s.noResults,
              style:
                  TextStyle(color: context.appColors.onScreen, fontSize: 16.h),
            ),
          );
        }

        return Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  context.s.resultsCount(state.pagination.total),
                  style:
                      TextStyle(color: context.appColors.muted, fontSize: 13.h),
                ),
              ),
            ),
            Expanded(
              child: NotificationListener<ScrollNotification>(
                onNotification: (notification) {
                  if (notification.metrics.pixels >=
                      notification.metrics.maxScrollExtent - 200) {
                    context.read<SearchBloc>().add(LoadMoreSearchEvent());
                  }
                  return false;
                },
                child: ListView.builder(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.sm,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  itemCount:
                      state.places.length + (state.isLoadingMore ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index >= state.places.length) {
                      // Loading the next page: one more card, as a skeleton.
                      return AppSkeleton(
                        child: SearchResultCard(place: SkeletonData.place()),
                      );
                    }

                    return SearchResultCard(place: state.places[index]);
                  },
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class SearchResultCard extends StatelessWidget {
  final Place place;

  const SearchResultCard({super.key, required this.place});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(bottom: AppSpacing.sm),
      child: Material(
        color: context.appColors.card,
        borderRadius: BorderRadius.circular(20.h),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          // A place from the skeleton (negative id) is not tappable.
          onTap: place.id < 0
              ? null
              : () => PlaceDetailsScreen.open(
                    context,
                    placeId: place.id,
                    preview: place,
                  ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadiusDirectional.horizontal(
                  start: Radius.circular(20.h),
                ),
                child: _PlaceImage(place: place),
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.all(AppSpacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        place.nameFor(arabic: context.s.isArabic),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16.h,
                          fontWeight: FontWeight.bold,
                          color: context.appColors.onCard,
                        ),
                      ),
                      SizedBox(height: AppSpacing.xxs),
                      Row(
                        children: [
                          Text(
                            context.s.placeType(place.type),
                            style: TextStyle(
                              fontSize: 12.h,
                              color: context.appColors.muted,
                            ),
                          ),
                          SizedBox(width: AppSpacing.sm),
                          Icon(
                            Icons.star_rounded,
                            size: 16.h,
                            color: context.appColors.accent,
                          ),
                          SizedBox(width: AppSpacing.xxs),
                          Text(
                            place.rating.toStringAsFixed(1),
                            style: TextStyle(
                                fontSize: 13.h,
                                color: context.appColors.onCard),
                          ),
                        ],
                      ),
                      SizedBox(height: AppSpacing.xs),
                      Text(
                        place.descriptionFor(arabic: context.s.isArabic),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 12.h, color: context.appColors.muted),
                      ),
                      PlacePhoneLine(place: place),
                      SizedBox(height: AppSpacing.xs),
                      PriceTag(place: place),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlaceImage extends StatelessWidget {
  final Place place;

  const _PlaceImage({required this.place});

  @override
  Widget build(BuildContext context) {
    final width = 100.h;
    final height = 120.h;

    Widget placeholder() => Container(
          width: width,
          height: height,
          color: context.appColors.divider,
          child: Icon(
            place.type == 'hotel' ? Icons.hotel : Icons.restaurant,
            color: context.appColors.muted,
          ),
        );

    if (place.images.isEmpty) return placeholder();

    return Image.network(
      imageUrl(place.images.first),
      width: width,
      height: height,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => placeholder(),
    );
  }
}

/// The first page of results while it loads: result cards with stand-in
/// content, as shimmering bones.
class SearchResultsSkeleton extends StatelessWidget {
  const SearchResultsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final places = SkeletonData.places(6);

    return AppSkeleton(
      child: ListView.builder(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        itemCount: places.length,
        itemBuilder: (context, index) => SearchResultCard(place: places[index]),
      ),
    );
  }
}
