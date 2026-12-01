import 'package:flutter/material.dart';

class AppColors {
  static const ube = Color(0xFF5B3FA8);
  static const ubeDark = Color(0xFF3F2A82);
  static const ubeLight = Color(0xFFE9E1F7);
  static const bg = Color(0xFFF6F3FB);
  static const calamansi = Color(0xFFF6C945);
  static const calamansiSoft = Color(0xFFFFF3C4);
  static const calamansiText = Color(0xFF8A6A00);
  static const green = Color(0xFF1E9E5A);
  static const greenSoft = Color(0xFFDDF3E6);
  static const red = Color(0xFFD83A4A);
  static const redSoft = Color(0xFFFBE3E6);
  static const ink = Color(0xFF1B1635);
  static const muted = Color(0xFF7B7794);
  static const line = Color(0xFFE5E0F0);
  static const grayChip = Color(0xFFE8E6EE);
}

class AppTheme {
  static ThemeData get light {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.ube,
        primary: AppColors.ube,
        surface: AppColors.bg,
      ),
      scaffoldBackgroundColor: AppColors.bg,
      textTheme: ThemeData.light().textTheme.apply(
            bodyColor: AppColors.ink,
            displayColor: AppColors.ink,
          ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        hintStyle: const TextStyle(color: AppColors.muted, fontSize: 14),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.ube, width: 1.5),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.ubeLight,
        labelTextStyle: WidgetStateProperty.all(
          const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }
}