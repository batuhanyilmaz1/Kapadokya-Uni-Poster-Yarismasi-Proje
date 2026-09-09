import 'package:flutter/material.dart';

class AppColors {
  static const Color forest = Color(0xFF2D5A3D);
  static const Color leaf = Color(0xFF4A8F5C);
  static const Color moss = Color(0xFF6BAF7A);
  static const Color earth = Color(0xFF6B5344);
  static const Color sand = Color(0xFFC4B5A0);
  static const Color cream = Color(0xFFF7F5F0);
  static const Color paper = Color(0xFFFFFFFF);
}

ThemeData buildAppTheme() {
  const seed = AppColors.forest;
  final base = ColorScheme.fromSeed(
    seedColor: seed,
    brightness: Brightness.light,
    primary: AppColors.forest,
    secondary: AppColors.leaf,
    surface: AppColors.paper,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: base,
    scaffoldBackgroundColor: AppColors.cream,
    appBarTheme: const AppBarTheme(
      centerTitle: true,
      elevation: 0,
      backgroundColor: AppColors.forest,
      foregroundColor: Colors.white,
    ),
    navigationBarTheme: NavigationBarThemeData(
      indicatorColor: AppColors.moss.withValues(alpha: 0.35),
      backgroundColor: AppColors.paper,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontWeight: s.contains(WidgetState.selected)
              ? FontWeight.w600
              : FontWeight.w500,
          fontSize: 12,
        ),
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: AppColors.paper,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.cream,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: AppColors.leaf,
      foregroundColor: Colors.white,
    ),
  );
}
