import 'package:flutter/material.dart';

/// Pastel palette and shadows matching the reference UI (soft pink, blue, navy).
class AppColors {
  AppColors._();

  static const Color background = Color(0xFFF5F6FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color pastelPink = Color(0xFFF8B4C4);
  static const Color pinkButton = Color(0xFFE8899E);
  static const Color navy = Color(0xFF1E3A5F);
  static const Color softBlue = Color(0xFF6BA3E8);
  static const Color textPrimary = Color(0xFF2D3142);
  static const Color textMuted = Color(0xFF8E92A3);
  static const Color searchBorder = Color(0xFFE2E4EE);
  /// E‑commerce style (promo banner, cream bands).
  static const Color promoRed = Color(0xFF8B1A1A);
  static const Color promoRedDeep = Color(0xFF6B1010);
  static const Color promoGold = Color(0xFFC9A227);
  static const Color creamBand = Color(0xFFF7F2EA);
  static const Color pillNavShadow = Color(0x1A000000);
}

/// Shared card shadow for rounded surfaces.
List<BoxShadow> cardShadow() {
  return [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.06),
      blurRadius: 18,
      offset: const Offset(0, 8),
    ),
  ];
}

ThemeData buildAppTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.softBlue,
      brightness: Brightness.light,
      surface: AppColors.surface,
    ),
    scaffoldBackgroundColor: AppColors.background,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      elevation: 0,
      centerTitle: true,
      foregroundColor: AppColors.textPrimary,
    ),
    fontFamily: 'Roboto',
  );
}
