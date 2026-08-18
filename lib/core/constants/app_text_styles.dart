import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// Centralized text styles. Fraunces is used for display/heading text
/// (serif, editorial feel for the brand name and disease titles) and Sora
/// for body/UI text (clean, geometric sans for readability) — the same
/// pairing used on the Tomatic web app, kept here for cross-platform unity.
class AppTextStyles {
  AppTextStyles._();

  static TextStyle get _fraunces => GoogleFonts.fraunces();
  static TextStyle get _sora => GoogleFonts.sora();

  // Splash / brand
  static TextStyle brandTitle = _fraunces.copyWith(
    fontSize: 32,
    fontWeight: FontWeight.w600,
    color: AppColors.textOnDark,
    letterSpacing: 0.5,
  );

  // Headings
  static TextStyle h1 = _fraunces.copyWith(
    fontSize: 28,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    height: 1.2,
  );

  static TextStyle h2 = _fraunces.copyWith(
    fontSize: 22,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    height: 1.25,
  );

  static TextStyle h3 = _fraunces.copyWith(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  // Body
  static TextStyle bodyLarge = _sora.copyWith(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
    height: 1.5,
  );

  static TextStyle bodyMedium = _sora.copyWith(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
    height: 1.5,
  );

  static TextStyle bodySmall = _sora.copyWith(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  // UI elements
  static TextStyle button = _sora.copyWith(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.textOnDark,
    letterSpacing: 0.3,
  );

  static TextStyle label = _sora.copyWith(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: AppColors.primaryGreen,
    letterSpacing: 0.4,
  );

  static TextStyle sectionHeading = _sora.copyWith(
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: AppColors.primaryGreen,
    letterSpacing: 0.2,
  );
}
