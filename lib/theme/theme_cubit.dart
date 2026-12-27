import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/cache/local_preferences.dart';

/// Manages the global app theme mode (System, Light, Dark) independently of user sessions.
class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit({required LocalPreferences preferences})
    : _preferences = preferences,
      super(preferences.readThemeMode());

  final LocalPreferences _preferences;

  Future<void> setThemeMode(ThemeMode mode) async {
    if (state == mode) return;
    emit(mode);
    await _preferences.saveThemeMode(mode);
  }

  static String labelFor(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.system => 'System',
      ThemeMode.light => 'Light',
      ThemeMode.dark => 'Dark',
    };
  }
}
