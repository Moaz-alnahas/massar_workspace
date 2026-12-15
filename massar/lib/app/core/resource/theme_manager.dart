import 'package:flutter/material.dart';
import 'package:massar/app/core/resource/app_colors.dart';
import 'package:massar/app/core/resource/font_manager.dart';

/// The app theme for [brightness]. Every colour comes from [AppColors], so
/// light and dark mode stay consistent; screens ask for colours by role
/// (`context.appColors.card`) instead of hard-coding them.
ThemeData getApplicationTheme({Brightness brightness = Brightness.dark}) {
  final isDark = brightness == Brightness.dark;
  final colors = isDark ? AppColors.dark : AppColors.light;

  final base = ThemeData(
    brightness: brightness,
    fontFamily: FontConstants.fontFamily,
  );

  return base.copyWith(
    extensions: [colors],
    colorScheme: (isDark ? const ColorScheme.dark() : const ColorScheme.light())
        .copyWith(
      primary: colors.onScreen,
      onPrimary: colors.screen,
      secondary: colors.accent,
      onSecondary: colors.screen,
      surface: colors.screen,
      onSurface: colors.onScreen,
      error: colors.error,
    ),
    scaffoldBackgroundColor: colors.screen,
    dividerColor: colors.divider,
    disabledColor: colors.muted,
    splashColor: Colors.transparent,
    // Calm, readable text: one family, normal letter spacing, a little more
    // line height for Arabic.
    textTheme: base.textTheme.apply(
      fontFamily: FontConstants.fontFamily,
      bodyColor: colors.onScreen,
      displayColor: colors.onScreen,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: colors.onField,
      selectionColor: colors.accent.withValues(alpha: 0.35),
      selectionHandleColor: colors.accent,
    ),
    iconTheme: IconThemeData(color: colors.onScreen),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: colors.onScreen),
    snackBarTheme: SnackBarThemeData(
      // inverse of the page, so it stands out in both modes
      backgroundColor: colors.onScreen,
      behavior: SnackBarBehavior.floating,
      contentTextStyle: TextStyle(
        color: colors.screen,
        fontFamily: FontConstants.fontFamily,
      ),
    ),
    cardTheme: CardThemeData(
      color: colors.card,
      elevation: 0,
      margin: EdgeInsets.zero,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: colors.card,
      titleTextStyle: TextStyle(
        color: colors.onCard,
        fontFamily: FontConstants.fontFamily,
        fontSize: FontSize.s18,
        fontWeight: FontWeightManager.semiBold,
      ),
      contentTextStyle: TextStyle(
        color: colors.onCard,
        fontFamily: FontConstants.fontFamily,
        fontSize: FontSize.s14,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: colors.onScreen),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: colors.screen,
      foregroundColor: colors.onScreen,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      titleTextStyle: TextStyle(
        color: colors.onScreen,
        fontFamily: FontConstants.fontFamily,
        fontSize: FontSize.s20,
        fontWeight: FontWeightManager.semiBold,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: colors.button,
        foregroundColor: colors.onButton,
        textStyle: const TextStyle(
          fontFamily: FontConstants.fontFamily,
          fontSize: FontSize.s16,
          fontWeight: FontWeightManager.medium,
        ),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.transparent,
    ),
    // Matches AppSwitch (lib/app/core/widget/app_switch.dart), so a plain
    // Switch/SwitchListTile anywhere looks the same: green track when on, a
    // white thumb with a check, a quiet grey track when off.
    switchTheme: SwitchThemeData(
      materialTapTargetSize: MaterialTapTargetSize.padded,
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return colors.muted.withValues(alpha: 0.5);
        }
        if (states.contains(WidgetState.selected) || !isDark) {
          return Colors.white;
        }
        return colors.muted;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return states.contains(WidgetState.disabled)
              ? colors.success.withValues(alpha: 0.4)
              : colors.success;
        }
        return isDark ? colors.field : colors.muted.withValues(alpha: 0.28);
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? colors.success
            : (isDark
                ? colors.muted.withValues(alpha: 0.45)
                : Colors.transparent),
      ),
      thumbIcon: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? Icon(Icons.check_rounded, color: colors.success)
            : null,
      ),
      overlayColor: WidgetStateProperty.all(
        colors.success.withValues(alpha: 0.12),
      ),
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: colors.navBar,
      elevation: 0,
      type: BottomNavigationBarType.fixed,
      selectedItemColor: colors.onScreen,
      unselectedItemColor: colors.muted,
      selectedLabelStyle: const TextStyle(
        fontFamily: FontConstants.fontFamily,
        fontSize: FontSize.s12,
        fontWeight: FontWeightManager.semiBold,
      ),
      unselectedLabelStyle: const TextStyle(
        fontFamily: FontConstants.fontFamily,
        fontSize: FontSize.s12,
      ),
      showSelectedLabels: true,
      showUnselectedLabels: true,
    ),
  );
}
