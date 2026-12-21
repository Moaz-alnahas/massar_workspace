import 'package:flutter/material.dart';

/// The kinds of place the app shows, in the order of the filter chips. The
/// names are in `AppStrings.categoryName`.
abstract final class PlaceCategory {
  static const religiousHistorical = 'religious_historical';
  static const palacesMuseums = 'palaces_museums';
  static const heritageSouqs = 'heritage_souqs';
  static const natureViews = 'nature_views';
  static const restaurantsCafes = 'restaurants_cafes';

  static const all = [
    religiousHistorical,
    palacesMuseums,
    heritageSouqs,
    natureViews,
    restaurantsCafes,
  ];

  static IconData icon(String? id) => switch (id) {
        religiousHistorical => Icons.mosque_outlined,
        palacesMuseums => Icons.account_balance_outlined,
        heritageSouqs => Icons.storefront_outlined,
        natureViews => Icons.landscape_outlined,
        restaurantsCafes => Icons.restaurant_rounded,
        _ => Icons.place_outlined,
      };
}
