import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../models/disease_info.dart';

/// Compact Material 3 pill badge for confidence, severity, or resolution state.
class StatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;

  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  factory StatusBadge.confidence(double confidence) {
    final color = AppColors.confidenceColor(confidence);
    return StatusBadge(
      label: '${(confidence * 100).toStringAsFixed(0)}%',
      color: color,
    );
  }

  factory StatusBadge.severity(DiseaseSeverity severity) {
    final color = switch (severity) {
      DiseaseSeverity.none => AppColors.success,
      DiseaseSeverity.low => const Color(0xFF0284C7),
      DiseaseSeverity.moderate => AppColors.warning,
      DiseaseSeverity.high => AppColors.error,
    };
    return StatusBadge(
      label: severity.label,
      color: color,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
