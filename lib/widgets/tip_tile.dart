import 'package:flutter/material.dart';
import '../core/constants/app_constants.dart';

/// A single photo-capture tip card rendered with Material 3 surface tokens.
class TipTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  /// Creates a compact illustration, title, and tip description row.
  const TipTile({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
  });

  /// Builds the visual tip card used in the scan guidance.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spaceMd),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: scheme.onPrimaryContainer, size: 20),
            ),
            const SizedBox(width: AppConstants.spaceMd),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 4),
                  Text(description, style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
