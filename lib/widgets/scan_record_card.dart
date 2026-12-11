import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../models/scan_record.dart';
import 'status_badge.dart';

/// Material 3 list card representing a locally saved leaf scan.
class ScanRecordCard extends StatelessWidget {
  final ScanRecord record;
  final VoidCallback onTap;
  final VoidCallback? onBookmarkToggle;

  /// Creates a tappable summary card for a saved scan.
  const ScanRecordCard({
    super.key,
    required this.record,
    required this.onTap,
    this.onBookmarkToggle,
  });

  /// Builds a scan summary with diagnosis, date, and optional metadata.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final info = record.diseaseInfo;
    final formattedDate =
        DateFormat('MMM d, y • HH:mm').format(record.createdAt);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              _ScanThumbnail(imagePath: record.imagePath, icon: info.icon),
              const SizedBox(width: AppConstants.spaceMd),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            info.displayName,
                            style: theme.textTheme.titleSmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusBadge.confidence(record.topConfidence),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formattedDate,
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (record.plantName != null)
                          _MiniTag(
                            icon: Icons.yard_outlined,
                            label: record.plantName!,
                            color: scheme.primary,
                          ),
                        if (record.isResolved)
                          const _MiniTag(
                            icon: Icons.task_alt_rounded,
                            label: 'Resolved',
                            color: AppColors.success,
                          ),
                        if (record.notes != null && record.notes!.isNotEmpty)
                          _MiniTag(
                            icon: Icons.notes_rounded,
                            label: 'Has notes',
                            color: scheme.onSurfaceVariant,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (onBookmarkToggle != null)
                IconButton(
                  tooltip:
                      record.isBookmarked ? 'Remove bookmark' : 'Bookmark scan',
                  onPressed: onBookmarkToggle,
                  icon: Icon(
                    record.isBookmarked
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    color: record.isBookmarked
                        ? scheme.secondary
                        : scheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScanThumbnail extends StatelessWidget {
  final String imagePath;
  final IconData icon;

  /// Creates a thumbnail that uses a disease icon when the image is missing.
  const _ScanThumbnail({required this.imagePath, required this.icon});

  /// Builds the saved image preview or a safe icon placeholder.
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final file = File(imagePath);
    final exists = imagePath.isNotEmpty && file.existsSync();

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 68,
        height: 68,
        color: scheme.surfaceContainer,
        child: exists
            ? Image.file(
                file,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Icon(icon, color: scheme.primary),
              )
            : Icon(icon, color: scheme.primary),
      ),
    );
  }
}

class _MiniTag extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  /// Creates a small metadata marker with a semantic color.
  const _MiniTag({
    required this.icon,
    required this.label,
    required this.color,
  });

  /// Builds the compact icon-and-label marker.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final visibleColor = AppColors.statusColor(color, theme.brightness);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: visibleColor),
          const SizedBox(width: 4),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 120),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(color: visibleColor),
            ),
          ),
        ],
      ),
    );
  }
}
