import 'dart:io';
import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/app_text_styles.dart';
import '../models/disease_info.dart';
import '../models/prediction_result.dart';
import '../widgets/app_buttons.dart';
import '../widgets/section_card.dart';
import 'prediction_screen.dart';

/// Displays the top prediction with its confidence, plus symptoms, cause
/// and management guidance — mirrors the sectioned layout from the
/// reference design (image + name, then Symptoms / Cause / Management).
class ResultsScreen extends StatelessWidget {
  final File image;
  final List<PredictionResult> results;

  const ResultsScreen({super.key, required this.image, required this.results});

  @override
  Widget build(BuildContext context) {
    final top = results.first;
    final info = DiseaseCatalog.byLabel(top.label);
    final isLowConfidence = top.confidence < AppConstants.confidenceThreshold;

    return Scaffold(
      appBar: AppBar(title: const Text('Results')),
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
              ClipRRect(
                borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                child: Image.file(
                  image,
                  width: double.infinity,
                  height: 220,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: AppConstants.spaceLg),

              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      info.isHealthy ? 'Healthy Leaf' : info.displayName,
                      style: AppTextStyles.h1,
                    ),
                  ),
                  _ConfidenceBadge(confidence: top.confidence),
                ],
              ),

              if (isLowConfidence) ...[
                const SizedBox(height: AppConstants.spaceSm),
                Container(
                  padding: const EdgeInsets.all(AppConstants.spaceSm),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, size: 18, color: AppColors.warning),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Confidence is below ${(AppConstants.confidenceThreshold * 100).toInt()}%. '
                          'Try a clearer, closer photo for a more reliable result.',
                          style: AppTextStyles.bodySmall.copyWith(color: AppColors.textPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: AppConstants.spaceLg),

              if (!info.isHealthy) ...[
                SectionCard(title: 'Symptoms', icon: Icons.visibility_rounded, content: info.symptoms),
                SectionCard(title: 'Cause', icon: Icons.biotech_rounded, content: info.cause),
                SectionCard(title: 'Management', icon: Icons.medical_services_rounded, content: info.management),
              ] else ...[
                SectionCard(title: 'Notes', icon: Icons.check_circle_rounded, content: info.symptoms),
                SectionCard(title: 'Upkeep', icon: Icons.eco_rounded, content: info.management),
              ],

              if (results.length > 1) ...[
                const SizedBox(height: AppConstants.spaceSm),
                Text('Other possibilities', style: AppTextStyles.sectionHeading),
                const SizedBox(height: AppConstants.spaceSm),
                ...results.skip(1).take(3).map((r) {
                  final altInfo = DiseaseCatalog.byLabel(r.label);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Expanded(child: Text(altInfo.displayName, style: AppTextStyles.bodyMedium)),
                        Text('${(r.confidence * 100).toStringAsFixed(0)}%', style: AppTextStyles.bodySmall),
                      ],
                    ),
                  );
                }),
              ],

              const SizedBox(height: AppConstants.spaceXl),
              PrimaryButton(
                label: 'Scan Another Leaf',
                icon: Icons.refresh_rounded,
                onPressed: () {
                  Navigator.of(context).pushReplacement(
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

class _ConfidenceBadge extends StatelessWidget {
  final double confidence;
  const _ConfidenceBadge({required this.confidence});

  @override
  Widget build(BuildContext context) {
    final color = AppColors.confidenceColor(confidence);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppConstants.radiusSm),
      ),
      child: Text(
        '${(confidence * 100).toStringAsFixed(0)}%',
        style: AppTextStyles.bodySmall.copyWith(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}
