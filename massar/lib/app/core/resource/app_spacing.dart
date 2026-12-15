import 'package:flutter/widgets.dart';
import 'package:massar/app/core/resource/sizer_utils.dart';

/// The one spacing scale of the app. Every gap (`SizedBox`), `Padding`,
/// `spacing:` and margin uses one of these steps, so screens line up.
///
/// The values scale with the screen width like the rest of the app (`.h`).
///
/// ```dart
/// Padding(padding: AppSpacing.screen, child: ...)
/// SizedBox(height: AppSpacing.md)
/// ```
abstract final class AppSpacing {
  /// 4: icon to its text, tiny gaps inside a line.
  static double get xxs => 4.h;

  /// 8: between lines of text in one card.
  static double get xs => 8.h;

  /// 12: inside cards, between list items.
  static double get sm => 12.h;

  /// 16: between blocks of one section.
  static double get md => 16.h;

  /// 20: the screen's side margin, between sections.
  static double get lg => 20.h;

  /// 24: before a new titled section.
  static double get xl => 24.h;

  /// 32: big breaks (under a header, above a form button).
  static double get xxl => 32.h;

  /// The left/right margin of every screen.
  static EdgeInsets get screenH => EdgeInsets.symmetric(horizontal: lg);

  /// A screen's content: side margin plus a little room top and bottom.
  static EdgeInsets get screen =>
      EdgeInsets.symmetric(horizontal: lg, vertical: md);

  /// Inside a card.
  static EdgeInsets get card => EdgeInsets.all(sm);
}
