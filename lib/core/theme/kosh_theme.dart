import 'package:flutter/material.dart';

import 'kosh_tokens.dart';

class KoshTheme {
  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: KoshTokens.primary,
      onPrimary: KoshTokens.onPrimary,
      secondary: KoshTokens.success,
      onSecondary: KoshTokens.ink,
      error: KoshTokens.danger,
      surface: KoshTokens.surface,
      onSurface: KoshTokens.text,
      onSurfaceVariant: KoshTokens.textMuted,
      outline: KoshTokens.line,
      outlineVariant: Color(0xFF222626),
      tertiary: KoshTokens.warning,
      primaryContainer: Color(0xFF1A2208),
      secondaryContainer: Color(0xFF142018),
    );
    return _base(scheme, KoshTokens.background);
  }

  static ThemeData light() {
    const scheme = ColorScheme.light(
      primary: Color(0xFF3D4A0A),
      onPrimary: KoshTokens.paper,
      secondary: Color(0xFF1F5C32),
      onSecondary: KoshTokens.paper,
      error: KoshTokens.danger,
      surface: KoshTokens.paperSurface,
      onSurface: KoshTokens.ink,
      onSurfaceVariant: Color(0xFF5C605A),
      outline: Color(0xFFE6E8E1),
      tertiary: Color(0xFF8A6A12),
    );
    return _base(scheme, const Color(0xFFF7F6F1));
  }

  static ThemeData _base(ColorScheme scheme, Color scaffold) {
    final dark = scheme.brightness == Brightness.dark;
    final text = TextTheme(
      displaySmall: TextStyle(
        fontSize: 44,
        fontWeight: FontWeight.w500,
        letterSpacing: -1.8,
        height: 1.05,
        color: scheme.onSurface,
      ),
      headlineSmall: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.4,
        color: scheme.onSurface,
      ),
      titleLarge: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        color: scheme.onSurface,
      ),
      titleMedium: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
      bodyLarge: TextStyle(fontSize: 15, height: 1.45, color: scheme.onSurface),
      bodyMedium: TextStyle(fontSize: 14, height: 1.4, color: scheme.onSurface),
      bodySmall: TextStyle(
        fontSize: 12,
        letterSpacing: 0.1,
        color: scheme.onSurfaceVariant,
      ),
      labelLarge: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.6,
        color: scheme.onSurfaceVariant,
      ),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: scheme.brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffold,
      textTheme: text,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffold,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: text.headlineSmall,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: dark ? const Color(0xFF0E1010) : scheme.surface,
        indicatorColor: scheme.primary.withValues(alpha: 0.16),
        elevation: 0,
        height: 64,
        labelTextStyle: WidgetStatePropertyAll(
          text.labelLarge?.copyWith(letterSpacing: 0.2, fontSize: 11),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primary.withValues(alpha: 0.16),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KoshTokens.r24),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? const Color(0xFF161A1A) : scheme.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary.withValues(alpha: 0.7)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: dark ? const Color(0xFF1C2222) : scheme.onSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KoshTokens.r16),
        ),
      ),
      dividerColor: scheme.outlineVariant,
      chipTheme: ChipThemeData(
        selectedColor: scheme.primary.withValues(alpha: 0.18),
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }
}
