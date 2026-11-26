import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeController {
  static final ValueNotifier<bool> isDark =
      ValueNotifier<bool>(false);

  static Future<void> loadTheme() async {
    final prefs = await SharedPreferences.getInstance();

    isDark.value = prefs.getBool('modeGelap') ?? false;
  }

  static Future<void> setDark(bool value) async {
    isDark.value = value;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('modeGelap', value);
  }
}