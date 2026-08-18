import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/app_text_styles.dart';

/// One labeled block on the Results screen — Symptoms, Cause, or Management —
/// matching the sectioned layout from the reference design.
class SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final String content;

  const SectionCard({
    super.key,
    required this.title,
    required this.icon,
    required this.content,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppConstants.spaceMd),
      margin: const EdgeInsets.only(bottom: AppConstants.spaceMd),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: AppColors.tomatoOrange),
              const SizedBox(width: 8),
              Text(title.toUpperCase(), style: AppTextStyles.sectionHeading),
            ],
          ),
          const SizedBox(height: AppConstants.spaceSm),
          Text(content, style: AppTextStyles.bodyLarge),
        ],
      ),
    );
  }
}
