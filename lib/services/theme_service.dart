import 'package:flutter/material.dart';

/// Holds active app brightness preference (Light Mode only).
class ThemeService {
  const ThemeService._();

  static final ValueNotifier<ThemeMode> themeMode = ValueNotifier<ThemeMode>(
    ThemeMode.light,
  );

  static bool get isDark => false;

  static void setDark(bool dark) {
    themeMode.value = ThemeMode.light;
  }

  static void toggle() {
    themeMode.value = ThemeMode.light;
  }
}
