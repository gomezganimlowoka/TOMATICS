import 'package:flutter/material.dart';

/// Single source of truth for every color used in Tomatic.
///
/// Import this anywhere a color is needed instead of hardcoding hex values,
/// so the whole app (splash, landing, home, prediction, results) stays
/// visually consistent and themeable from one place.
class AppColors {
  AppColors._();

  // Brand
  static const Color primaryGreen = Color.fromARGB(255, 87, 130, 112); // deep green (brand)
  static const Color deepGreen = Color(0xFF12352A); // darker shade, headers
  static const Color leafGreen = Color(0xFF52B788); // mid accent green
  static const Color mintGreen = Color(0xFFD8F3DC); // soft tint / chips

  static const Color tomatoOrange = Color(0xFFE85D2C); // primary accent
  static const Color tomatoRed = Color(0xFFD62828); // alerts / disease tag

  // Surfaces
  static const Color background = Color(0xFFFAFAF7);
  static const Color surface = Colors.white;
  static const Color surfaceMuted = Color(0xFFF3F4EF);

  // Text
  static const Color textPrimary = Color(0xFF1B1B1B);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textOnDark = Color(0xFFF5F5F0);

  // Status
  static const Color success = Color(0xFF2D6A4F);
  static const Color warning = Color(0xFFE8A317);
  static const Color error = Color(0xFFDC2626);

  // Misc
  static const Color divider = Color(0xFFE5E7EB);
  static const Color shadow = Color(0x1A000000);

  /// Gradient used behind the splash screen icon.
  static const List<Color> splashGradient = [primaryGreen, deepGreen];

  /// Confidence-based color for result badges.
  static Color confidenceColor(double confidence) {
    if (confidence >= 0.8) return success;
    if (confidence >= 0.6) return warning;
    return error;
  }
}
