import 'package:flutter/material.dart';

/// The app's colors by *role*, so a screen asks for "the card color" or "the
/// muted text color" and gets the right one in light and dark mode.
///
/// Both palettes were checked for contrast: body text is at least 7:1 on its
/// surface, muted text and accents at least 4.5:1 (WCAG AA), in light and
/// dark mode alike. Dark mode is fully dark (forms included), so nothing
/// flashes white at night.
///
/// The app is black, white and one gold: every highlight, whatever it means
/// (selected, discount, error), is a gold, so there is no other hue to add.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  /// Page background and the text/icons drawn straight on it.
  final Color screen;
  final Color onScreen;

  /// Secondary text, hints and inactive icons.
  final Color muted;

  /// Raised surfaces on the page (cards, chips, dropdowns) and their content.
  final Color card;
  final Color onCard;

  /// The rounded sheet the sign-in/sign-up forms sit on and its text.
  final Color sheet;
  final Color onSheet;

  /// Text fields and their text.
  final Color field;
  final Color onField;

  /// Filled buttons and their label.
  final Color button;
  final Color onButton;

  /// Thin separators and subtle fills.
  final Color divider;

  /// Bottom navigation bar background.
  final Color navBar;

  /// The gold: selected chips, tags, stars, links and the heritage artwork.
  final Color accent;

  /// Error messages and destructive actions (delete). Readable on [sheet] and
  /// [screen] in both modes.
  final Color error;

  /// Discounts and savings, and the text drawn on a [success] fill.
  final Color success;
  final Color onSuccess;

  const AppColors({
    required this.screen,
    required this.onScreen,
    required this.muted,
    required this.card,
    required this.onCard,
    required this.sheet,
    required this.onSheet,
    required this.field,
    required this.onField,
    required this.button,
    required this.onButton,
    required this.divider,
    required this.navBar,
    required this.accent,
    required this.error,
    required this.success,
    required this.onSuccess,
  });

  static const dark = AppColors(
    screen: Color(0xFF0E0E10),
    onScreen: Color(0xFFF2F2F2),
    muted: Color(0xFFA3A3A3),
    card: Color(0xFF19181D),
    onCard: Color(0xFFF2F2F2),
    sheet: Color(0xFF19181D),
    onSheet: Color(0xFFF2F2F2),
    field: Color(0xFF242329),
    onField: Color(0xFFF2F2F2),
    button: Color(0xFFF2F2F2),
    onButton: Color(0xFF0E0E10),
    divider: Color(0x24FFFFFF),
    navBar: Color(0xFF131316),
    accent: Color(0xFFD4AF37),
    error: Color(0xFFD4AF37),
    success: Color(0xFFD4AF37),
    onSuccess: Color(0xFF0E0E10),
  );

  static const light = AppColors(
    screen: Color(0xFFF4F5F7),
    onScreen: Color(0xFF1C1C1E),
    muted: Color(0xFF6B6B70),
    card: Color(0xFFFFFFFF),
    onCard: Color(0xFF1C1C1E),
    sheet: Color(0xFFFFFFFF),
    onSheet: Color(0xFF1C1C1E),
    field: Color(0xFFF0F1F3),
    onField: Color(0xFF1C1C1E),
    button: Color(0xFF1C1C1E),
    onButton: Color(0xFFFFFFFF),
    divider: Color(0x1A000000),
    navBar: Color(0xFFFFFFFF),
    accent: Color(0xFF8A6510),
    error: Color(0xFF8A6510),
    success: Color(0xFF8A6510),
    onSuccess: Color(0xFFFFFFFF),
  );

  @override
  AppColors copyWith({
    Color? screen,
    Color? onScreen,
    Color? muted,
    Color? card,
    Color? onCard,
    Color? sheet,
    Color? onSheet,
    Color? field,
    Color? onField,
    Color? button,
    Color? onButton,
    Color? divider,
    Color? navBar,
    Color? accent,
    Color? error,
    Color? success,
    Color? onSuccess,
  }) =>
      AppColors(
        screen: screen ?? this.screen,
        onScreen: onScreen ?? this.onScreen,
        muted: muted ?? this.muted,
        card: card ?? this.card,
        onCard: onCard ?? this.onCard,
        sheet: sheet ?? this.sheet,
        onSheet: onSheet ?? this.onSheet,
        field: field ?? this.field,
        onField: onField ?? this.onField,
        button: button ?? this.button,
        onButton: onButton ?? this.onButton,
        divider: divider ?? this.divider,
        navBar: navBar ?? this.navBar,
        accent: accent ?? this.accent,
        error: error ?? this.error,
        success: success ?? this.success,
        onSuccess: onSuccess ?? this.onSuccess,
      );

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      screen: Color.lerp(screen, other.screen, t)!,
      onScreen: Color.lerp(onScreen, other.onScreen, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      card: Color.lerp(card, other.card, t)!,
      onCard: Color.lerp(onCard, other.onCard, t)!,
      sheet: Color.lerp(sheet, other.sheet, t)!,
      onSheet: Color.lerp(onSheet, other.onSheet, t)!,
      field: Color.lerp(field, other.field, t)!,
      onField: Color.lerp(onField, other.onField, t)!,
      button: Color.lerp(button, other.button, t)!,
      onButton: Color.lerp(onButton, other.onButton, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      navBar: Color.lerp(navBar, other.navBar, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      error: Color.lerp(error, other.error, t)!,
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
    );
  }
}

extension AppColorsContext on BuildContext {
  /// Falls back to [AppColors.dark] when the theme has no [AppColors] (a bare
  /// `MaterialApp` in a test).
  AppColors get appColors =>
      Theme.of(this).extension<AppColors>() ?? AppColors.dark;
}
