import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ThemeSettings {
  static const String _themeModeKey = 'sensus_theme_mode';

  static const ThemeMode defaultThemeMode = ThemeMode.system;

  static final ValueNotifier<ThemeMode> themeMode = ValueNotifier<ThemeMode>(
    defaultThemeMode,
  );

  static Future<void> init({FlutterSecureStorage? storage}) async {
    try {
      final s = storage ?? const FlutterSecureStorage();
      final stored = await s.read(key: _themeModeKey);
      themeMode.value = ThemeMode.values.firstWhere(
        (value) => value.name == stored,
        orElse: () => defaultThemeMode,
      );
    } catch (_) {
      themeMode.value = defaultThemeMode;
    }
  }

  static Future<void> setThemeMode(
    ThemeMode value, {
    FlutterSecureStorage? storage,
  }) async {
    themeMode.value = value;
    try {
      final s = storage ?? const FlutterSecureStorage();
      await s.write(key: _themeModeKey, value: value.name);
    } catch (_) {}
  }

  static String labelFor(ThemeMode value) {
    switch (value) {
      case ThemeMode.system:
        return 'System';
      case ThemeMode.light:
        return 'Light';
      case ThemeMode.dark:
        return 'Dark';
    }
  }
}
