import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';
import 'package:massar/app/core/secure_storage/secure_storage.dart';
import 'package:massar/app/core/settings/settings_event.dart';
import 'package:massar/app/core/settings/settings_state.dart';

/// App-wide language and light/dark mode. The new value is applied at once
/// and saved; a failed save never undoes what the user just picked.
class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  SettingsBloc({SettingsState initial = const SettingsState()}) : super(initial) {
    on<LanguageChangedEvent>(_onLanguage);
    on<ThemeModeChangedEvent>(_onThemeMode);
  }

  Future<void> _onLanguage(
    LanguageChangedEvent event,
    Emitter<SettingsState> emit,
  ) async {
    if (!AppLanguage.supported.contains(event.code)) return;
    emit(state.copyWith(languageCode: event.code));
    try {
      await secureStorage.setLanguage(event.code);
    } catch (_) {}
  }

  Future<void> _onThemeMode(
    ThemeModeChangedEvent event,
    Emitter<SettingsState> emit,
  ) async {
    final mode = event.mode == ThemeMode.light ? ThemeMode.light : ThemeMode.dark;
    emit(state.copyWith(themeMode: mode));
    try {
      await secureStorage.setThemeMode(mode == ThemeMode.light ? 'light' : 'dark');
    } catch (_) {}
  }
}
