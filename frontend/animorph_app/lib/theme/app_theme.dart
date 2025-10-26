import 'package:flutter/material.dart';

class AppTheme {
  static const Color lavender = Color(0xFFB4A5D8);
  static const Color indigo = Color(0xFF6366F1);
  static const Color magenta = Color(0xFFE91E63);
  static const Color darkBg = Color(0xFF1A1A2E);
  static const Color cardBg = Color(0xFF16213E);

  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: const ColorScheme.light(
      primary: indigo,
      secondary: magenta,
      tertiary: lavender,
      surface: Colors.white,
    ),
    scaffoldBackgroundColor: const Color(0xFFFAFAFA),
    appBarTheme: const AppBarTheme(elevation: 0, centerTitle: true),
    cardTheme: const CardThemeData(
      // 👈 diferencia
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      ),
    ),
  );

  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: const ColorScheme.dark(
      primary: lavender,
      secondary: magenta,
      tertiary: indigo,
      surface: cardBg,
    ),
    scaffoldBackgroundColor: darkBg,
    appBarTheme: const AppBarTheme(elevation: 0, centerTitle: true),
    cardTheme: const CardThemeData(
      // 👈 diferencia
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      ),
    ),
  );
}
