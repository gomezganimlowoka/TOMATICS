import 'package:flutter/material.dart';
import '../core/constants/app_constants.dart';

/// Material 3 sectioned information card (Symptoms, Cause, Management, Notes).
class SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final String content;
  final Color? accentColor;

  /// Creates a titled information card with an icon and explanatory content.
  const SectionCard({
    super.key,
    required this.title,
    required this.icon,
    required this.content,
    this.accentColor,
  });

  /// Builds the section heading and its associated text content.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final iconColor = accentColor ?? scheme.secondary;

    return Card(
      margin: const EdgeInsets.only(bottom: AppConstants.spaceMd),
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 18, color: iconColor),
                ),
                const SizedBox(width: 10),
                Text(
                  title.toUpperCase(),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: scheme.primary,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppConstants.spaceSm + 2),
            Text(content, style: theme.textTheme.bodyLarge),
          ],
        ),
      ),
    );
  }
}
