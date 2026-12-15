import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

abstract class SettingsEvent extends Equatable {
  const SettingsEvent();

  @override
  List<Object> get props => [];
}

/// [code] is a language code from `AppLanguage.supported` ("en" / "ar").
class LanguageChangedEvent extends SettingsEvent {
  final String code;
  const LanguageChangedEvent(this.code);

  @override
  List<Object> get props => [code];
}

class ThemeModeChangedEvent extends SettingsEvent {
  final ThemeMode mode;
  const ThemeModeChangedEvent(this.mode);

  @override
  List<Object> get props => [mode];
}
