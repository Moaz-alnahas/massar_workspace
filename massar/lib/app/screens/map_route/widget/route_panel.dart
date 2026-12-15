import 'package:flutter/material.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/app_spacing.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/widget/app_skeleton.dart';
import 'package:massar/app/core/widget/custom_btn.dart';
import 'package:massar/app/core/widget/helper_text.dart';
import 'package:massar/app/screens/map_route/bloc/map_route_state.dart';

/// The card at the bottom of the route map: distance and time, or what is
/// wrong with the location and the one button that fixes it, plus "Open in
/// Google Maps" (always there, so the user is never stuck).
class RoutePanel extends StatelessWidget {
  final MapRouteState state;
  final VoidCallback onRetry;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenGoogleMaps;

  const RoutePanel({
    super.key,
    required this.state,
    required this.onRetry,
    required this.onOpenSettings,
    required this.onOpenGoogleMaps,
  });

  static String formatDistance(AppStrings s, int meters) {
    if (meters < 1000) return s.distanceM('$meters');
    final km = meters / 1000;
    return s.distanceKm(km >= 100 ? km.round().toString() : km.toStringAsFixed(1));
  }

  static String formatDuration(AppStrings s, int seconds) {
    final minutes = (seconds / 60).ceil();
    if (minutes < 60) return s.durationMin(minutes < 1 ? 1 : minutes);
    return s.durationHours(minutes ~/ 60, minutes % 60);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(20.h),
        border: Border.all(color: colors.divider),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 200),
        alignment: Alignment.topCenter,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: state.locationStatus.isProblem
              ? _problem(context)
              : _route(context),
        ),
      ),
    );
  }

  List<Widget> _route(BuildContext context) {
    final s = context.s;
    final colors = context.appColors;
    final route = state.route;
    final loading = state.isLoading || route == null;

    final distance = route?.distanceMeters;
    final duration = route?.durationSeconds;
    final straight = route?.isStraightLine ?? false;

    final String headline;
    if (loading) {
      headline = '00.0 km · 00 min';
    } else if (straight) {
      headline = distance == null
          ? s.openInGoogleMaps
          : s.straightDistance(formatDistance(s, distance));
    } else {
      headline = [
        if (distance != null) formatDistance(s, distance),
        if (duration != null) formatDuration(s, duration),
      ].join(' · ');
    }

    return [
      AppSkeleton(
        enabled: loading,
        child: Row(
          children: [
            Icon(
              straight ? Icons.straighten_rounded : Icons.directions_car_rounded,
              color: colors.onCard,
              size: 22.h,
            ),
            SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                headline,
                style: TextStyle(
                  color: colors.onCard,
                  fontSize: 17.h,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
      SizedBox(height: AppSpacing.xs),
      HelperText(
        loading
            ? (state.locationStatus == UserLocationStatus.locating
                ? s.findingLocation
                : s.loadingRoute)
            : (straight ? s.straightLineNote : s.routeHelp),
        icon: straight && !loading
            ? Icons.warning_amber_rounded
            : Icons.info_outline_rounded,
      ),
      SizedBox(height: AppSpacing.sm),
      _GoogleMapsButton(onPressed: onOpenGoogleMaps, primary: straight),
    ];
  }

  List<Widget> _problem(BuildContext context) {
    final s = context.s;
    final colors = context.appColors;

    final (IconData icon, String message, String action, VoidCallback onAction) =
        switch (state.locationStatus) {
      UserLocationStatus.serviceDisabled => (
          Icons.location_disabled_rounded,
          s.locationServiceOff,
          s.turnOnLocation,
          onOpenSettings,
        ),
      UserLocationStatus.denied => (
          Icons.location_off_rounded,
          s.locationDenied,
          s.allowLocation,
          onRetry,
        ),
      UserLocationStatus.deniedForever => (
          Icons.lock_outline_rounded,
          s.locationDeniedForever,
          s.openSettings,
          onOpenSettings,
        ),
      _ => (
          Icons.gps_not_fixed_rounded,
          s.locationError,
          s.tryAgain,
          onRetry,
        ),
    };

    return [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: colors.error, size: 22.h),
          SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: colors.onCard,
                fontSize: 14.h,
                height: 1.45,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
      SizedBox(height: AppSpacing.sm),
      CustomButton(
        height: 50.h,
        borderRadius: 14.h,
        onPressed: onAction,
        widget: Text(
          action,
          style: TextStyle(
            color: colors.onButton,
            fontSize: 15.h,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      SizedBox(height: AppSpacing.xs),
      _GoogleMapsButton(onPressed: onOpenGoogleMaps, primary: false),
    ];
  }
}

class _GoogleMapsButton extends StatelessWidget {
  final VoidCallback onPressed;

  /// Filled when it is the main way forward (straight-line fallback).
  final bool primary;

  const _GoogleMapsButton({required this.onPressed, required this.primary});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final label = Text(
      context.s.openInGoogleMaps,
      style: TextStyle(
        color: primary ? colors.onButton : colors.onCard,
        fontSize: 15.h,
        fontWeight: FontWeight.w600,
      ),
    );
    final icon = Icon(
      Icons.open_in_new_rounded,
      size: 18.h,
      color: primary ? colors.onButton : colors.onCard,
    );

    if (primary) {
      return CustomButton(
        height: 50.h,
        borderRadius: 14.h,
        onPressed: onPressed,
        icon: icon,
        widget: label,
      );
    }

    return SizedBox(
      height: 50.h,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: icon,
        label: label,
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: colors.divider, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14.h),
          ),
        ),
      ),
    );
  }
}
