import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:massar/app/core/secure_storage/secure_storage.dart';
import 'package:massar/app/core/settings/settings_bloc.dart';
import 'package:massar/app/core/settings/settings_event.dart';
import 'package:massar/app/core/settings/settings_state.dart';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  group('SettingsState.load', () {
    test('first launch: dark and English (the app\'s original look)', () async {
      final state = await SettingsState.load();

      expect(state.themeMode, ThemeMode.dark);
      expect(state.languageCode, 'en');
      expect(state.locale, const Locale('en'));
    });

    test('reads what was saved', () async {
      FlutterSecureStorage.setMockInitialValues({
        'app_language': 'ar',
        'app_theme_mode': 'light',
      });

      final state = await SettingsState.load();

      expect(state.languageCode, 'ar');
      expect(state.themeMode, ThemeMode.light);
    });

    test('an unknown saved value falls back to the defaults', () async {
      FlutterSecureStorage.setMockInitialValues({
        'app_language': 'klingon',
        'app_theme_mode': 'purple',
      });

      final state = await SettingsState.load();

      expect(state.languageCode, 'en');
      expect(state.themeMode, ThemeMode.dark);
    });
  });

  group('SettingsBloc', () {
    test('changing the language applies at once and is saved', () async {
      final bloc = SettingsBloc();
      addTearDown(bloc.close);

      bloc.add(const LanguageChangedEvent('ar'));
      await bloc.stream.firstWhere((s) => s.languageCode == 'ar');

      expect(bloc.state.locale, const Locale('ar'));
      expect(await secureStorage.getLanguage(), 'ar');
    });

    test('an unsupported language is ignored', () async {
      final bloc = SettingsBloc();
      addTearDown(bloc.close);

      bloc.add(const LanguageChangedEvent('fr'));
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(bloc.state.languageCode, 'en');
      expect(await secureStorage.getLanguage(), isNull);
    });

    test('light and dark are applied and saved', () async {
      final bloc = SettingsBloc();
      addTearDown(bloc.close);

      bloc.add(const ThemeModeChangedEvent(ThemeMode.light));
      await bloc.stream.firstWhere((s) => s.themeMode == ThemeMode.light);
      expect(bloc.state.isDark, isFalse);
      expect(await secureStorage.getThemeMode(), 'light');

      bloc.add(const ThemeModeChangedEvent(ThemeMode.dark));
      await bloc.stream.firstWhere((s) => s.themeMode == ThemeMode.dark);
      expect(await secureStorage.getThemeMode(), 'dark');
    });

    test('"system" is not offered: anything but light means dark', () async {
      final bloc = SettingsBloc(
          initial: const SettingsState(themeMode: ThemeMode.light));
      addTearDown(bloc.close);

      bloc.add(const ThemeModeChangedEvent(ThemeMode.system));
      await bloc.stream.firstWhere((s) => s.themeMode == ThemeMode.dark);

      expect(await secureStorage.getThemeMode(), 'dark');
    });

    test('the choices survive a restart (a new bloc reads them back)', () async {
      final first = SettingsBloc();
      first.add(const LanguageChangedEvent('ar'));
      first.add(const ThemeModeChangedEvent(ThemeMode.light));
      await first.stream.firstWhere(
          (s) => s.languageCode == 'ar' && s.themeMode == ThemeMode.light);
      await first.close();

      final second = SettingsBloc(initial: await SettingsState.load());
      addTearDown(second.close);

      expect(second.state.languageCode, 'ar');
      expect(second.state.themeMode, ThemeMode.light);
    });

    test('logging out does not reset the preferences', () async {
      final bloc = SettingsBloc();
      addTearDown(bloc.close);
      bloc.add(const LanguageChangedEvent('ar'));
      await bloc.stream.firstWhere((s) => s.languageCode == 'ar');

      await secureStorage.logout();

      expect(await secureStorage.getLanguage(), 'ar');
    });
  });
}
