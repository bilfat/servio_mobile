import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists and broadcasts the active [ThemeMode] (`system`, `light`, `dark`).
class ThemeController extends ChangeNotifier {
  static const String storageKey = 'servio_theme_mode';

  ThemeMode _themeMode = ThemeMode.system;

  ThemeMode get themeMode => _themeMode;

  /// Returns `true` when explicit Dark Mode is active.
  bool get isDark => _themeMode == ThemeMode.dark;

  /// Loads persisted [ThemeMode] from `SharedPreferences`.
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    final loaded = _parseThemeMode(raw);
    if (loaded != _themeMode) {
      _themeMode = loaded;
      notifyListeners();
    }
  }

  /// Updates and persists [mode].
  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode != mode) {
      _themeMode = mode;
      notifyListeners();
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(storageKey, mode.name);
  }

  /// Toggles between Light and Dark mode; resolves `system` using [platformBrightness].
  Future<void> toggleLightDark({Brightness? platformBrightness}) async {
    final next = switch (_themeMode) {
      ThemeMode.dark => ThemeMode.light,
      ThemeMode.light => ThemeMode.dark,
      ThemeMode.system =>
        platformBrightness == Brightness.dark
            ? ThemeMode.light
            : ThemeMode.dark,
    };
    await setThemeMode(next);
  }

  static ThemeMode _parseThemeMode(String? value) {
    return switch (value) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }
}
