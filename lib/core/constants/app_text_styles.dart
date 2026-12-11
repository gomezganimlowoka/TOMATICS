import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// Centralized typography pairing Fraunces (editorial display/headings) with
/// Sora (clean geometric UI & body copy).
class AppTextStyles {
  AppTextStyles._();

  /// Base display font used by all Fraunces text styles.
  static TextStyle get _fraunces => GoogleFonts.fraunces();

  /// Base interface font used by all Sora text styles.
  static TextStyle get _sora => GoogleFonts.sora();

  /// Builds the app-wide Material text roles using the supplied color scheme.
  static TextTheme buildTextTheme(ColorScheme scheme) {
    return TextTheme(
      displaySmall: _fraunces.copyWith(
        fontSize: 32,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
        height: 1.15,
      ),
      headlineMedium: _fraunces.copyWith(
        fontSize: 26,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
        height: 1.2,
      ),
      headlineSmall: _fraunces.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
        height: 1.25,
      ),
      titleLarge: _sora.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
      titleMedium: _sora.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
      titleSmall: _sora.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
      bodyLarge: _sora.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        color: scheme.onSurface,
        height: 1.5,
      ),
      bodyMedium: _sora.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: scheme.onSurfaceVariant,
        height: 1.5,
      ),
      bodySmall: _sora.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: scheme.onSurfaceVariant,
      ),
      labelLarge: _sora.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
      ),
      labelMedium: _sora.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.3,
      ),
      labelSmall: _sora.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.4,
      ),
    );
  }

  // Legacy-friendly static getters used in splash / custom headings
  /// Large Fraunces brand heading.
  static TextStyle get brandTitle => _fraunces.copyWith(
        fontSize: 32,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
        letterSpacing: 0.4,
      );

  /// Primary level-one Fraunces heading.
  static TextStyle get h1 => _fraunces.copyWith(
        fontSize: 26,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
        height: 1.2,
      );

  /// Secondary level-two Fraunces heading.
  static TextStyle get h2 => _fraunces.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
        height: 1.25,
      );

  /// Compact Sora heading for small sections.
  static TextStyle get h3 => _sora.copyWith(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      );

  /// Large Sora body copy with comfortable line spacing.
  static TextStyle get bodyLarge => _sora.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        color: AppColors.textPrimary,
        height: 1.5,
      );

  /// Standard Sora body copy for descriptions.
  static TextStyle get bodyMedium => _sora.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: AppColors.textSecondary,
        height: 1.5,
      );

  /// Small Sora body copy for secondary information.
  static TextStyle get bodySmall => _sora.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: AppColors.textSecondary,
      );

  /// Sora text style for button labels.
  static TextStyle get button => _sora.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
      );

  /// Emphasized Sora style for section labels.
  static TextStyle get sectionHeading => _sora.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AppColors.primaryGreen,
        letterSpacing: 0.5,
      );
}
