import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:massar/app/core/bloc/app_bloc.dart';
import 'package:massar/app/core/bloc/app_state.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/widget/curtain_slide_route.dart';
import 'package:massar/app/screens/login/view/login_screen.dart';

/// Guests never see prices: they get a "Sign in" prompt instead.
/// When the login succeeds the app state changes to logged-in and this
/// rebuilds with the real price, so the user is right where they were.
class PriceTag extends StatelessWidget {
  final Place place;

  /// Size of the price text.
  final double? fontSize;

  const PriceTag({super.key, required this.place, this.fontSize});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AppBloc, AppState>(
      builder: (context, state) {
        // A price in words ("Free") gives no numbers away, so guests see it.
        if (place.priceLabel != null) {
          return Text(
            context.s.dataLabel(place.priceLabel!),
            style: TextStyle(
              fontSize: fontSize ?? 13.h,
              fontWeight: FontWeight.w500,
              color: context.appColors.onCard,
            ),
          );
        }
        // Imported places have no prices: say so rather than a zero price.
        if (!place.hasPrice) {
          return Text(
            context.s.notSpecified,
            style: TextStyle(
              fontSize: fontSize ?? 13.h,
              color: context.appColors.muted,
            ),
          );
        }
        if (state is IsLoggedIn) {
          return Text(
            priceRangeText(place),
            style: TextStyle(
              fontSize: fontSize ?? 13.h,
              fontWeight: FontWeight.w500,
              color: context.appColors.onCard,
            ),
          );
        }

        return GestureDetector(
          onTap: () {
            Navigator.of(context).push(
              CurtainSlideRoute(page: LoginScreen()),
            );
          },
          child: Text(
            context.s.signInToViewPrice,
            style: TextStyle(
              fontSize: fontSize ?? 13.h,
              fontWeight: FontWeight.w500,
              color: context.appColors.accent,
              decoration: TextDecoration.underline,
              decorationColor: context.appColors.accent,
            ),
          ),
        );
      },
    );
  }
}

/// "\$10 - \$40", or just "\$10" when both ends are the same.
String priceRangeText(Place place) {
  String format(String value) {
    final number = double.tryParse(value);
    return number == null ? value : formatNumber(number);
  }

  final min = format(place.minPrice);
  final max = format(place.maxPrice);
  return min == max ? '\$$min' : '\$$min - \$$max';
}
