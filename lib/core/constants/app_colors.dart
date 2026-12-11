import 'package:flutter/material.dart';

/// Semantic brand palette for Tomatic's Material 3 light and dark themes.
class AppColors {
  AppColors._();

  // Brand seeds & accents
  static const Color primaryGreen = Color(0xFF245C43);
  static const Color deepGreen = Color(0xFF173E2E);
  static const Color leafGreen = Color(0xFF86CFA6);
  static const Color mintGreen = Color(0xFFD8F3DC);

  static const Color tomatoOrange = Color(0xFFC2410C);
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
  static const Color textPrimary = Color(0xFF000000);
  static const Color textSecondary = Color(0xFF343A35);
  static const Color textOnDark = Color(0xFFF7F9F6);

  // Status
  static const Color success = Color(0xFF166534);
  static const Color warning = Color(0xFF9A6700);
  static const Color error = Color(0xFFB91C1C);
  static const Color low = Color(0xFF0369A1);

  // High-contrast status colors for dark surfaces
  static const Color darkSuccess = Color(0xFF86EFAC);
  static const Color darkWarning = Color(0xFFFBBF24);
  static const Color darkError = Color(0xFFFCA5A5);
  static const Color darkLow = Color(0xFF7DD3FC);

  /// Maps semantic status colors to higher-contrast variants in dark mode.
  static Color statusColor(Color color, Brightness brightness) {
    if (brightness == Brightness.dark) {
      if (color == success) return darkSuccess;
      if (color == warning) return darkWarning;
      if (color == error) return darkError;
      if (color == low) return darkLow;
    }
    return color;
  }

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
