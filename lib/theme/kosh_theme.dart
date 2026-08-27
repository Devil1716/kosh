import 'package:flutter/material.dart';

class KoshTheme {
  static const Color ink = Color(0xFF10231C);
  static const Color leaf = Color(0xFF1F6F54);
  static const Color mint = Color(0xFFB7E4C7);
  static const Color sand = Color(0xFFF4EFE6);
  static const Color rust = Color(0xFFB23A48);

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: leaf,
      brightness: Brightness.light,
      surface: sand,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: sand,
      appBarTheme: AppBarTheme(
        backgroundColor: sand,
        foregroundColor: ink,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: const TextStyle(
          color: ink,
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: leaf,
        foregroundColor: Colors.white,
      ),
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: mint,
      brightness: Brightness.dark,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: leaf,
        foregroundColor: Colors.white,
      ),
    );
  }
}
