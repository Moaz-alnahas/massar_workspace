import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:massar/app/core/secure_storage/secure_storage.dart';

class AppLanguage {
  static const english = 'en';
  static const arabic = 'ar';
  static const supported = [english, arabic];

  /// Shown in the language's own script, whatever language is active.
  static String nativeName(String code) => code == arabic ? 'العربية' : 'English';
}

/// The user's preferences. Light and dark are the only modes offered (the
/// app was designed dark first, so dark stays the default).
class SettingsState extends Equatable {
  final ThemeMode themeMode;
  final String languageCode;

  const SettingsState({
    this.themeMode = ThemeMode.dark,
    this.languageCode = AppLanguage.english,
  });

  Locale get locale => Locale(languageCode);
  bool get isDark => themeMode == ThemeMode.dark;

  SettingsState copyWith({ThemeMode? themeMode, String? languageCode}) =>
      SettingsState(
        themeMode: themeMode ?? this.themeMode,
        languageCode: languageCode ?? this.languageCode,
      );

  /// Reads the saved preferences; anything missing or unknown falls back to
  /// the defaults, so a corrupted value can never stop the app starting.
  static Future<SettingsState> load() async {
    try {
      final language = await secureStorage.getLanguage();
      final mode = await secureStorage.getThemeMode();
      return SettingsState(
        languageCode: AppLanguage.supported.contains(language)
            ? language!
            : AppLanguage.english,
        themeMode: mode == 'light' ? ThemeMode.light : ThemeMode.dark,
      );
    } catch (_) {
      return const SettingsState();
    }
  }

  @override
  List<Object> get props => [themeMode, languageCode];
}
