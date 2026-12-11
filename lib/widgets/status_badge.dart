import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../models/disease_info.dart';

/// Compact Material 3 pill badge for confidence, severity, or resolution state.
class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;

  /// Creates a badge with an explicit label, color, and optional icon.
  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  /// Creates a badge whose color and label reflect prediction confidence.
  factory StatusBadge.confidence(double confidence) {
    final color = AppColors.confidenceColor(confidence);
    return StatusBadge(
      label: '${(confidence * 100).toStringAsFixed(0)}%',
      color: color,
    );
  }

  /// Creates a badge using the semantic color for a disease severity.
  factory StatusBadge.severity(DiseaseSeverity severity) {
    final color = switch (severity) {
      DiseaseSeverity.none => AppColors.success,
      DiseaseSeverity.low => AppColors.low,
      DiseaseSeverity.moderate => AppColors.warning,
      DiseaseSeverity.high => AppColors.error,
    };
    return StatusBadge(
      label: severity.label,
      color: color,
    );
  }

  /// Builds a compact pill that remains legible in both theme modes.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textColor = AppColors.statusColor(color, theme.brightness);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: textColor.withValues(alpha: isDark ? 0.18 : 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: textColor.withValues(alpha: 0.38)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: textColor),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: textColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
