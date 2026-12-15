import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/bloc/app_bloc.dart';
import 'package:massar/app/core/bloc/app_state.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/network/network_status.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/widget/curtain_slide_route.dart';
import 'package:massar/app/core/widget/primary_button.dart';
import 'package:massar/app/screens/login/view/login_screen.dart';
import 'package:massar/app/screens/place_details/widget/rating_stars.dart';
import 'package:massar/app/screens/place_rating/bloc/place_rating_bloc.dart';
import 'package:massar/app/screens/place_rating/bloc/place_rating_event.dart';
import 'package:massar/app/screens/place_rating/bloc/place_rating_state.dart';

/// The place's average stars and number of ratings, and the user's own
/// stars to tap. Guests get a "Sign in to rate" button instead. Needs a
/// [PlaceRatingBloc] above it.
class PlaceRatingCard extends StatelessWidget {
  const PlaceRatingCard({super.key});

  Future<void> _rate(BuildContext context, int stars) async {
    HapticFeedback.selectionClick();
    final bloc = context.read<PlaceRatingBloc>();
    final result = await showModalBottomSheet<_SheetResult>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.appColors.sheet,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.h)),
      ),
      builder: (_) => _RateSheet(
        initialStars: stars,
        initialComment: bloc.state.myComment ?? '',
        canRemove: bloc.state.myRating != null,
      ),
    );
    if (result == null) return;
    if (result.remove) {
      bloc.add(const PlaceRatingRemoved());
    } else {
      bloc.add(PlaceRatingSubmitted(result.stars, comment: result.comment));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final s = context.s;

    return BlocConsumer<PlaceRatingBloc, PlaceRatingState>(
      listenWhen: (previous, current) =>
          previous.status != current.status &&
          (current.status == NetworkStatus.success ||
              current.status == NetworkStatus.failure),
      listener: (context, state) {
        final text = state.status == NetworkStatus.failure
            ? s.message(state.errorMessage)
            : (state.lastAction == RatingAction.removed
                ? s.ratingRemoved
                : s.ratingSaved);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(text)));
      },
      builder: (context, state) {
        return Container(
          padding: EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(18.h),
            border: Border.all(color: colors.divider),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Average, stars and count
              Semantics(
                container: true,
                label: '${s.ratingLabel(state.average.toStringAsFixed(1))}, '
                    '${s.ratingsCount(state.count)}',
                child: ExcludeSemantics(
                  // Centred, so it looks the same in Arabic and English and
                  // does not shift when the numbers change after rating.
                  child: Center(
                    key: const ValueKey('rating_summary'),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 250),
                              child: Text(
                                state.average.toStringAsFixed(1),
                                key: ValueKey(state.average.toStringAsFixed(1)),
                                style: TextStyle(
                                  color: colors.onCard,
                                  fontSize: 34.h,
                                  fontWeight: FontWeight.w700,
                                  height: 1.1,
                                ),
                              ),
                            ),
                            if (state.isSaving) ...[
                              SizedBox(width: AppSpacing.xs),
                              SizedBox(
                                width: 16.h,
                                height: 16.h,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: colors.muted,
                                ),
                              ),
                            ],
                          ],
                        ),
                        SizedBox(height: AppSpacing.xxs),
                        RatingStars(rating: state.average, size: 22.h),
                        SizedBox(height: AppSpacing.xxs),
                        Text(
                          s.ratingsCount(state.count),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: colors.muted,
                            fontSize: 13.h,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Divider(height: AppSpacing.xl, color: colors.divider),
              BlocBuilder<AppBloc, AppState>(
                builder: (context, auth) {
                  if (auth is! IsLoggedIn) {
                    return SizedBox(
                      width: double.infinity,
                      height: 48.h,
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          CurtainSlideRoute(page: const LoginScreen()),
                        ),
                        icon: Icon(Icons.login_rounded, color: colors.onCard),
                        label: Text(
                          s.signInToRate,
                          style: TextStyle(
                            color: colors.onCard,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: colors.divider, width: 1.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14.h),
                          ),
                        ),
                      ),
                    );
                  }

                  // Full width, so a short helper line cannot pull the
                  // stars off centre.
                  return SizedBox(
                    width: double.infinity,
                    child: Column(
                      key: const ValueKey('rating_mine'),
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          state.myRating == null ? s.ratePlace : s.yourRating,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: colors.onCard,
                            fontSize: 15.h,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: AppSpacing.xxs),
                        _TapStars(
                          value: state.myRating ?? 0,
                          enabled: !state.isSaving,
                          onTap: (stars) => _rate(context, stars),
                        ),
                        if (state.myComment != null) ...[
                          SizedBox(height: AppSpacing.xxs),
                          Text(
                            '“${state.myComment}”',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: colors.onCard,
                              fontSize: 13.h,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                        SizedBox(height: AppSpacing.xs),
                        Text(
                          state.myRating == null
                              ? s.tapToRate
                              : s.tapToChangeRating,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: colors.muted, fontSize: 13.h),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Five big stars; tapping star n means "n stars".
class _TapStars extends StatelessWidget {
  final int value;
  final bool enabled;
  final ValueChanged<int> onTap;

  const _TapStars({
    required this.value,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(5, (i) {
        final n = i + 1;
        final filled = n <= value;
        return IconButton(
          tooltip: context.s.starsLabel(n),
          onPressed: enabled ? () => onTap(n) : null,
          padding: EdgeInsets.zero,
          visualDensity: VisualDensity.compact,
          icon: AnimatedScale(
            scale: filled ? 1.08 : 1,
            duration: const Duration(milliseconds: 150),
            child: Icon(
              filled ? Icons.star_rounded : Icons.star_outline_rounded,
              size: 34.h,
              color: filled ? colors.accent : colors.muted,
            ),
          ),
        );
      }),
    );
  }
}

class _SheetResult {
  final int stars;
  final String? comment;
  final bool remove;

  const _SheetResult({this.stars = 0, this.comment, this.remove = false});
}

/// Pick 1-5 stars, add an optional comment, save (or remove the rating).
class _RateSheet extends StatefulWidget {
  final int initialStars;
  final String initialComment;
  final bool canRemove;

  const _RateSheet({
    required this.initialStars,
    required this.initialComment,
    required this.canRemove,
  });

  @override
  State<_RateSheet> createState() => _RateSheetState();
}

class _RateSheetState extends State<_RateSheet> {
  late int _stars = widget.initialStars;
  late final _comment = TextEditingController(text: widget.initialComment);

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final s = context.s;

    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.lg,
        right: AppSpacing.lg,
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              s.ratePlace,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.onSheet,
                fontSize: 18.h,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: AppSpacing.sm),
            Container(
              alignment: Alignment.center,
              child: _TapStars(
                value: _stars,
                enabled: true,
                onTap: (n) => setState(() => _stars = n),
              ),
            ),
            Text(
              s.starsLabel(_stars),
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.muted, fontSize: 13.h),
            ),
            SizedBox(height: AppSpacing.md),
            TextField(
              controller: _comment,
              maxLength: 500,
              maxLines: 3,
              minLines: 2,
              textInputAction: TextInputAction.done,
              style: TextStyle(color: colors.onField),
              decoration: InputDecoration(
                hintText: s.commentHint,
                hintStyle: TextStyle(color: colors.muted),
                filled: true,
                fillColor: colors.field,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14.h),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            SizedBox(height: AppSpacing.sm),
            PrimaryButton(
              label: s.saveRating,
              onPressed: () => Navigator.pop(
                context,
                _SheetResult(
                  stars: _stars,
                  comment: _comment.text.trim().isEmpty
                      ? null
                      : _comment.text.trim(),
                ),
              ),
            ),
            if (widget.canRemove) ...[
              SizedBox(height: AppSpacing.xs),
              TextButton(
                onPressed: () =>
                    Navigator.pop(context, const _SheetResult(remove: true)),
                child: Text(
                  s.removeRating,
                  style: TextStyle(color: colors.error),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
