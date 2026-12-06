import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sensus/services/theme_settings.dart';

void main() {
  tearDown(() {
    ThemeSettings.themeMode.value = ThemeSettings.defaultThemeMode;
  });

  test('labels theme modes', () {
    expect(ThemeSettings.labelFor(ThemeMode.system), 'System');
    expect(ThemeSettings.labelFor(ThemeMode.light), 'Light');
    expect(ThemeSettings.labelFor(ThemeMode.dark), 'Dark');
  });

  test('set theme mode updates the notifier', () async {
    await ThemeSettings.setThemeMode(ThemeMode.dark);

    expect(ThemeSettings.themeMode.value, ThemeMode.dark);
  });

  test('falls back to system when storage is unavailable', () async {
    ThemeSettings.themeMode.value = ThemeMode.dark;

    await ThemeSettings.init();

    expect(ThemeSettings.themeMode.value, ThemeSettings.defaultThemeMode);
  });
}
