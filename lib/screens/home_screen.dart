import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/app_text_styles.dart';
import '../widgets/app_buttons.dart';
import '../widgets/tip_tile.dart';
import 'prediction_screen.dart';

/// Guides the user on how to capture a good photo before they run a
/// prediction — lighting, framing, background, etc.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppConstants.appName)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.spaceLg,
            AppConstants.spaceSm,
            AppConstants.spaceLg,
            AppConstants.spaceXl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Get the best results', style: AppTextStyles.h1),
              const SizedBox(height: 6),
              Text(
                'A few tips before you scan a leaf — these make a real '
                'difference in detection accuracy.',
                style: AppTextStyles.bodyMedium,
              ),
              const SizedBox(height: AppConstants.spaceLg),

              const TipTile(
                icon: Icons.wb_sunny_rounded,
                title: 'Use natural light',
                description: 'Photograph in daylight or bright indoor light. Avoid deep shadows or flash glare.',
              ),
              const SizedBox(height: AppConstants.spaceMd),
              const TipTile(
                icon: Icons.center_focus_strong_rounded,
                title: 'Fill the frame with one leaf',
                description: 'Get close enough that a single leaf takes up most of the photo, in sharp focus.',
              ),
              const SizedBox(height: AppConstants.spaceMd),
              const TipTile(
                icon: Icons.crop_square_rounded,
                title: 'Use a plain background',
                description: 'Hold the leaf against soil, a table, or your hand rather than a busy background.',
              ),
              const SizedBox(height: AppConstants.spaceMd),
              const TipTile(
                icon: Icons.grain_rounded,
                title: 'Show the affected area clearly',
                description: 'If you see spots or discoloration, center the photo on that part of the leaf.',
              ),

              const SizedBox(height: AppConstants.spaceXl),
              Container(
                padding: const EdgeInsets.all(AppConstants.spaceMd),
                decoration: BoxDecoration(
                  color: AppColors.mintGreen,
                  borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded, color: AppColors.primaryGreen),
                    const SizedBox(width: AppConstants.spaceSm),
                    Expanded(
                      child: Text(
                        'Detection runs entirely on your device — no internet connection needed.',
                        style: AppTextStyles.bodyMedium.copyWith(color: AppColors.primaryGreen),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.spaceXl),
              PrimaryButton(
                label: 'Start Detection',
                icon: Icons.camera_alt_rounded,
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const PredictionScreen()),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
