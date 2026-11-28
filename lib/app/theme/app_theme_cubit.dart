import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Cubit managing app-wide theme mode (system, light, dark) with persistence.
class AppThemeCubit extends Cubit<ThemeMode> {
  static const String _themePrefsKey = 'app_theme_mode';
  final SharedPreferences? _prefs;

  AppThemeCubit({SharedPreferences? prefs})
    : _prefs = prefs,
      super(_loadSavedTheme(prefs));

  static ThemeMode _loadSavedTheme(SharedPreferences? prefs) {
    if (prefs == null) return ThemeMode.system;
    final saved = prefs.getString(_themePrefsKey);
    switch (saved) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    emit(mode);
    if (_prefs != null) {
      switch (mode) {
        case ThemeMode.light:
          await _prefs.setString(_themePrefsKey, 'light');
          break;
        case ThemeMode.dark:
          await _prefs.setString(_themePrefsKey, 'dark');
          break;
        case ThemeMode.system:
          await _prefs.setString(_themePrefsKey, 'system');
          break;
      }
    }
  }

  void toggleTheme() {
    if (state == ThemeMode.dark) {
      setThemeMode(ThemeMode.light);
    } else {
      setThemeMode(ThemeMode.dark);
    }
  }
}
