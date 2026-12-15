import 'package:flutter/material.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';

/// Keeps the app phone-sized on wide windows (laptop browser, desktop).
///
/// Narrow windows (phones) are left alone. On a wider one the app is drawn in
/// a centred column of [MAX_APP_WIDTH] with a plain backdrop on both sides, and
/// the `MediaQuery` inside reports that column's size, so dialogs, sheets and
/// snackbars size themselves to the column and not to the whole window.
class AppFrame extends StatelessWidget {
  final Widget child;

  const AppFrame({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth <= MAX_APP_WIDTH) return child;

        final media = MediaQuery.of(context);
        final size = Size(MAX_APP_WIDTH, constraints.maxHeight);
        final dark = Theme.of(context).brightness == Brightness.dark;

        return ColoredBox(
          color: dark ? Colors.black : const Color(0xFFE3E3E3),
          child: Center(
            child: SizedBox(
              width: size.width,
              height: size.height,
              child: ClipRect(
                child: MediaQuery(
                  data: media.copyWith(size: size),
                  child: child,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
