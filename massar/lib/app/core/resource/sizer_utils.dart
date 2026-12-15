import 'package:flutter/material.dart';

const num DESIGN_WIDTH_REFERENCE = 375.0;
const num DESIGN_HEIGHT_REFERENCE = 812.0;
const num DESIGN_STATUS_BAR = 0;

/// The widest the app is ever drawn. `.h` scales by (width / 375), so on a
/// laptop-sized window everything would come out several times too big; wider
/// windows get a centred column of this width instead (see `AppFrame`).
const double MAX_APP_WIDTH = 480.0;

extension ResponsiveExtension on num {
  double get _width => SizeUtils.width;
  double get _height => SizeUtils.height;

  double get h {
    if (_width == 0) return toDouble();
    return ((this * _width) / DESIGN_WIDTH_REFERENCE).toDouble();
  }

  double get v {
    if (_height == 0) return toDouble();
    return ((this * _height) / DESIGN_HEIGHT_REFERENCE).toDouble();
  }

  double get fSize {
    if (_width == 0) return toDouble();
    return ((this * _width) / DESIGN_WIDTH_REFERENCE).toDouble();
  }

  double isNonZero({num defaultValue = 0.0}) {
    return toDouble() > 0 ? toDouble() : defaultValue.toDouble();
  }

  double toDoubleValue({int fractionDigits = 2}) {
    return double.parse(toStringAsFixed(fractionDigits));
  }
}

// ----------------------------------------------------------------------
// 4. Sizer Utilities (Corrected)
// ----------------------------------------------------------------------
enum DeviceType { mobile, tablet, desktop }

typedef ResponsiveBuild = Widget Function(
    BuildContext context, Orientation orientation, DeviceType deviceType);

class Sizer extends StatelessWidget {
  const Sizer({Key? key, required this.builder}) : super(key: key);

  final ResponsiveBuild builder;

  @override
  Widget build(BuildContext context) {
    // Note: initialize is removed or simplified to only calculate screen size
    return LayoutBuilder(builder: (context, constraints) {
      return OrientationBuilder(builder: (context, orientation) {
        SizeUtils.setScreenSize(constraints, orientation);
        return builder(context, orientation, SizeUtils.deviceType);
      });
    });
  }
}

// ignore_for_file: must_be_immutable
class SizeUtils {
  static late BoxConstraints boxConstraints;
  static late Orientation orientation;
  static late DeviceType deviceType;
  static late double height;
  static late double width;

  // *** REMOVED initialize() method which was resetting DESIGN_WIDTH/HEIGHT ***

  static void setScreenSize(
    BoxConstraints constraints,
    Orientation currentOrientation,
  ) {
    boxConstraints = constraints;
    orientation = currentOrientation;

    // Always use constraints.maxWidth and constraints.maxHeight
    // These represent the physical dimensions of the available screen space.
    width = boxConstraints.maxWidth
        .isNonZero(defaultValue: DESIGN_WIDTH_REFERENCE)
        .clamp(0.0, MAX_APP_WIDTH)
        .toDouble();
    height = boxConstraints.maxHeight
        .isNonZero(defaultValue: DESIGN_HEIGHT_REFERENCE);

    // Determine device type based on width
    if (width < 600) {
      deviceType = DeviceType.mobile;
    } else if (width < 1200) {
      deviceType = DeviceType.tablet;
    } else {
      deviceType = DeviceType.desktop;
    }
  }
}
