import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeDatabase {
  static const String _themeKey = 'app_theme_mode';

  // Default theme is Light Mode.
  static final ValueNotifier<ThemeMode> themeNotifier =
      ValueNotifier<ThemeMode>(
    ThemeMode.light,
  );

  // Load the saved theme when the app starts.
  static Future<void> initialize() async {
    final prefs =
        await SharedPreferences.getInstance();

    final savedTheme =
        prefs.getString(_themeKey);

    if (savedTheme == 'dark') {
      themeNotifier.value =
          ThemeMode.dark;
    } else {
      themeNotifier.value =
          ThemeMode.light;
    }
  }

  // Change and save the theme.
  static Future<void> setThemeMode(
    ThemeMode mode,
  ) async {
    final prefs =
        await SharedPreferences.getInstance();

    themeNotifier.value =
        mode;

    if (mode == ThemeMode.dark) {
      await prefs.setString(
        _themeKey,
        'dark',
      );
    } else {
      await prefs.setString(
        _themeKey,
        'light',
      );
    }
  }

  // Used by the Profile page subtitle.
  static String getThemeName(
    ThemeMode mode,
  ) {
    if (mode == ThemeMode.dark) {
      return 'Dark mode';
    }

    return 'Light mode';
  }
}