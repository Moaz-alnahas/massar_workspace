import 'package:flutter/material.dart';
import 'package:massar/app/core/l10n/app_strings.dart';
import 'package:massar/app/core/model/models.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';
import 'package:massar/app/core/utils/external_maps.dart';
import 'package:massar/app/screens/map_route/view/map_route_screen.dart';

/// "Directions": opens the route map for a place that has a location. A place
/// without one (not set by the admin yet) is searched in Google Maps instead.
class DirectionsButton extends StatelessWidget {
  final Place place;

  /// Filled when it is the only action (no phone to call).
  final bool primary;

  const DirectionsButton({super.key, required this.place, this.primary = false});

  Future<void> _open(BuildContext context) async {
    if (place.hasLocation) {
      await MapRouteScreen.open(context, place);
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final failed = context.s.couldNotOpenMaps;
    final query = [place.name, if (place.provinceName != null) place.provinceName!]
        .join(', ');
    final opened = await ExternalMaps.open(ExternalMaps.search(query));
    if (!opened) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(failed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final fg = primary ? colors.onButton : colors.onScreen;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14.h),
    );
    // Shrinks to fit rather than being cut ("Direct...").
    final label = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        context.s.directions,
        maxLines: 1,
        style:
            TextStyle(color: fg, fontSize: 16.h, fontWeight: FontWeight.w600),
      ),
    );
    final icon = Icon(Icons.directions_rounded, size: 20.h, color: fg);

    return SizedBox(
      height: 52.h,
      child: primary
          ? ElevatedButton.icon(
              onPressed: () => _open(context),
              icon: icon,
              label: label,
              style: ElevatedButton.styleFrom(
                elevation: 0,
                backgroundColor: colors.button,
                shape: shape,
              ),
            )
          : OutlinedButton.icon(
              onPressed: () => _open(context),
              icon: icon,
              label: label,
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: colors.onScreen.withValues(alpha: 0.35), width: 1.5),
                shape: shape,
              ),
            ),
    );
  }
}
