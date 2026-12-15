import 'package:flutter/material.dart';

/// The app's loading animation. The GIF is made of light dots, so on the
/// light theme its colours are inverted to keep it visible.
class AppLoader extends StatelessWidget {
  final double width;

  const AppLoader({super.key, required this.width});

  /// Inverts R, G and B and leaves the transparency alone.
  static const _invert = ColorFilter.matrix(<double>[
    -1, 0, 0, 0, 255, //
    0, -1, 0, 0, 255,
    0, 0, -1, 0, 255,
    0, 0, 0, 1, 0,
  ]);

  @override
  Widget build(BuildContext context) {
    final image = Image.asset("assets/images/splash.gif", width: width);

    if (Theme.of(context).brightness == Brightness.dark) return image;
    return ColorFiltered(colorFilter: _invert, child: image);
  }
}
