import 'package:flutter/material.dart';

/// Application-wide Material 3 theme configuration.
/// The warm gold seed comes from the MyReader app icon.
class AppTheme {
  const AppTheme._();

  static const Color seedColor = Color(0xFFC8952B);

  static ThemeData get lightTheme => _themeFor(Brightness.light);

  static ThemeData get darkTheme => _themeFor(Brightness.dark);

  static ThemeData _themeFor(Brightness brightness) {
    final ColorScheme colorScheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: brightness,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      appBarTheme: _appBarTheme(colorScheme),
      cardTheme: _cardTheme(),
      inputDecorationTheme: _inputTheme(),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  static AppBarTheme _appBarTheme(ColorScheme colorScheme) {
    return AppBarTheme(
      centerTitle: false,
      backgroundColor: colorScheme.surface,
      foregroundColor: colorScheme.onSurface,
      scrolledUnderElevation: 1,
      elevation: 0,
    );
  }

  static CardThemeData _cardTheme() {
    return CardThemeData(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }

  static InputDecorationTheme _inputTheme() {
    return InputDecorationTheme(
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      filled: true,
    );
  }
}
