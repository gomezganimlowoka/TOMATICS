import 'package:flutter/material.dart';

/// Semantic brand palette for Tomatic's Material 3 light and dark themes.
class AppColors {
  AppColors._();

  // Brand seeds & accents
  static const Color primaryGreen = Color(0xFF2D6A4F);
  static const Color deepGreen = Color(0xFF1B4332);
  static const Color leafGreen = Color(0xFF52B788);
  static const Color mintGreen = Color(0xFFD8F3DC);

  static const Color tomatoOrange = Color(0xFFE85D2C);
  static const Color tomatoRed = Color(0xFFD62828);

  // Light surfaces
  static const Color background = Color(0xFFFAFAF7);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF2F4EE);

  // Dark surfaces
  static const Color darkBackground = Color(0xFF101511);
  static const Color darkSurface = Color(0xFF171D18);
  static const Color darkSurfaceMuted = Color(0xFF212922);

  // Text
  static const Color textPrimary = Color(0xFF1A1C1A);
  static const Color textSecondary = Color(0xFF5F665F);
  static const Color textOnDark = Color(0xFFF5F6F2);

  // Status
  static const Color success = Color(0xFF2D6A4F);
  static const Color warning = Color(0xFFD97706);
  static const Color error = Color(0xFFDC2626);

  // Dividers
  static const Color divider = Color(0xFFE2E6DF);
  static const Color darkDivider = Color(0xFF2B342C);

  /// Confidence-based status color for prediction badges.
  static Color confidenceColor(double confidence) {
    if (confidence >= 0.80) return success;
    if (confidence >= 0.60) return warning;
    return error;
  }
}
