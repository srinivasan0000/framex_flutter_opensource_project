import 'package:flutter/material.dart';

extension ThemeContext on BuildContext {
  ThemeData get theme => Theme.of(this);
  ColorScheme get colors => theme.colorScheme;
  bool get isDarkMode => theme.brightness == Brightness.dark;
}

class AppTheme {
  const AppTheme._();

  static const Color baseLightColor = Color(0xFF6366F1);
  static const Color baseDarkColor = Color(0xFF71717A);

  static final ThemeData lightTheme = ThemeData(
    brightness: Brightness.light,
    useMaterial3: true,
    scaffoldBackgroundColor: const Color(0xFFF8FAFC),
    colorScheme: ColorScheme.fromSeed(
      seedColor: baseLightColor,
      brightness: Brightness.light,
      surface: Colors.white,
      outline: const Color(0xFFE2E8F0),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: Color(0xFF0F172A),
      elevation: 0,
      scrolledUnderElevation: 0,
      shape: Border(
        bottom: BorderSide(color: Color(0xFFE2E8F0), width: 1),
      ),
    ),
    cardTheme: const CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(8)),
        side: BorderSide(color: Color(0xFFE2E8F0), width: 1),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: Color(0xFFE2E8F0),
      space: 1,
      thickness: 1,
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: Colors.white,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        side: BorderSide(color: Color(0xFFE2E8F0), width: 1),
      ),
    ),
  );

  static final ThemeData darkTheme = ThemeData(
    brightness: Brightness.dark,
    useMaterial3: true,
    scaffoldBackgroundColor: const Color(0xFF09090B),
    colorScheme: ColorScheme.fromSeed(
      seedColor: baseDarkColor,
      brightness: Brightness.dark,
      surface: const Color(0xFF18181B),
      outline: const Color(0xFF27272A),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF18181B),
      foregroundColor: Color(0xFFF4F4F5),
      elevation: 0,
      scrolledUnderElevation: 0,
      shape: Border(
        bottom: BorderSide(color: Color(0xFF27272A), width: 1),
      ),
    ),
    cardTheme: const CardThemeData(
      color: Color(0xFF18181B),
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(8)),
        side: BorderSide(color: Color(0xFF27272A), width: 1),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: Color(0xFF27272A),
      space: 1,
      thickness: 1,
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: Color(0xFF18181B),
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        side: BorderSide(color: Color(0xFF27272A), width: 1),
      ),
    ),
  );
}
