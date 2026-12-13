import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../core/localization/app_localizations.dart';
import '../repositories/auth_repository.dart';
import '../repositories/scan_repository.dart';
import '../widgets/app_buttons.dart';
import '../widgets/scan_record_card.dart';
import '../widgets/tip_tile.dart';
import 'results_screen.dart';

/// Material 3 Home dashboard combining quick scan launch, local field stats,
/// recent saved scans, and leaf photography guidance.
class HomeScreen extends StatelessWidget {
  final ScanRepository? repository;
  final AuthRepository? authRepository;
  final ValueChanged<int>? onNavigateToTab;

  /// Creates the dashboard with optional repositories and tab navigation.
  const HomeScreen({
    super.key,
    this.repository,
    this.authRepository,
    this.onNavigateToTab,
  });

  /// Builds the dashboard, field statistics, recent scans, and capture tips.
  @override
  Widget build(BuildContext context) {
    final repo = repository ?? ScanRepository.instance;
    final authRepo = authRepository ?? AuthRepository.instance;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: l10n.t(
            theme.brightness == Brightness.dark
                ? 'switch_to_light'
                : 'switch_to_dark',
          ),
          icon: Icon(
            theme.brightness == Brightness.dark
                ? Icons.light_mode_outlined
                : Icons.dark_mode_outlined,
          ),
          onPressed: () {
            repo.setThemeMode(
              theme.brightness == Brightness.dark
                  ? ThemeMode.light
                  : ThemeMode.dark,
            );
          },
        ),
        title: Row(
          children: [
            ClipOval(
              child: Image.asset(
                'assets/images/happy.png',
                width: 30,
                height: 30,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 10),
            const Text(AppConstants.appName),
          ],
        ),
        actions: [
          ListenableBuilder(
            listenable: authRepo,
            builder: (context, _) {
              final user = authRepo.currentUser;
              if (user == null) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(right: AppConstants.spaceMd),
                child: ActionChip(
                  avatar: CircleAvatar(
                    backgroundColor: scheme.primaryContainer,
                    foregroundColor: scheme.onPrimary,
                    child: Text(
                      user.initials,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: scheme.onPrimary,
                      ),
                    ),
                  ),
                  label: Text(user.firstName),
                  onPressed: () => onNavigateToTab?.call(5),
                ),
              );
            },
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: repo,
        builder: (context, _) {
          final stats = repo.stats;
          final recent = repo.recentScans;

          return SafeArea(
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
                  _HeroScanBanner(
                    onStartScan: () => onNavigateToTab?.call(1),
                  ),
                  const SizedBox(height: AppConstants.spaceLg),

                  // Local field summary
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        l10n.t('field_summary'),
                        style: theme.textTheme.titleMedium,
                      ),
                      if (stats.totalScans > 0)
                        TextButton(
                          onPressed: () => onNavigateToTab?.call(2),
                          child: Text(l10n.t('view_history')),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppConstants.spaceSm),
                  Row(
                    children: [
                      Expanded(
                        child: _StatTile(
                          label: l10n.t('total_scans'),
                          value: '${stats.totalScans}',
                          icon: Icons.analytics_outlined,
                          color: scheme.primary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StatTile(
                          label: l10n.t('healthy'),
                          value: '${stats.healthyCount}',
                          icon: Icons.eco_outlined,
                          color: AppColors.success,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _StatTile(
                          label: l10n.t('active_issues'),
                          value: '${stats.activeIssueCount}',
                          icon: Icons.warning_amber_rounded,
                          color: stats.activeIssueCount > 0
                              ? scheme.secondary
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: AppConstants.spaceLg),

                  if (recent.isNotEmpty) ...[
                    Text(
                      l10n.t('recent_scans'),
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppConstants.spaceSm),
                    ...recent.map(
                      (record) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: ScanRecordCard(
                          record: record,
                          onBookmarkToggle: () =>
                              repo.toggleBookmark(record.id),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => ResultsScreen.fromRecord(
                                  record: record,
                                  repository: repo,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: AppConstants.spaceMd),
                  ] else ...[
                    Card(
                      color: scheme.surfaceContainerLow,
                      child: Padding(
                        padding: const EdgeInsets.all(AppConstants.spaceMd),
                        child: Row(
                          children: [
                            Icon(
                              Icons.inventory_2_outlined,
                              color: scheme.primary,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'No saved scans yet. Your diagnoses, plant tags, '
                                'and notes are stored securely on this device.',
                                style: theme.textTheme.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppConstants.spaceLg),
                  ],

                  Text(
                    l10n.t('capture_tips'),
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppConstants.spaceSm),
                  const TipTile(
                    icon: Icons.wb_sunny_rounded,
                    title: 'Use natural light',
                    description:
                        'Photograph in daylight or bright indoor light. Avoid deep shadows or flash glare.',
                  ),
                  const SizedBox(height: 10),
                  const TipTile(
                    icon: Icons.center_focus_strong_rounded,
                    title: 'Fill the frame with one leaf',
                    description:
                        'Get close enough that a single leaf takes up most of the photo, in sharp focus.',
                  ),
                  const SizedBox(height: 10),
                  const TipTile(
                    icon: Icons.crop_square_rounded,
                    title: 'Use a plain background',
                    description:
                        'Hold the leaf against soil, a table, or your hand rather than a busy background.',
                  ),
                  const SizedBox(height: 10),
                  const TipTile(
                    icon: Icons.grain_rounded,
                    title: 'Center the affected area',
                    description:
                        'If you see spots or discoloration, keep that region sharp and centered.',
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Displays the primary scan call to action on the dashboard.
class _HeroScanBanner extends StatelessWidget {
  final VoidCallback onStartScan;

  /// Creates the banner with the callback that opens the scan tab.
  const _HeroScanBanner({required this.onStartScan});

  /// Builds the highlighted scan prompt.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);

    return Card(
      color: scheme.primaryContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spaceLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),
            Text(
              l10n.isChichewa
                  ? 'Yang\'anani mbewu yanu ya tomato mwachangu'
                  : 'Check your tomato crop in seconds',
              style: theme.textTheme.headlineSmall?.copyWith(
                color: scheme.onPrimaryContainer,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              l10n.isChichewa
                  ? 'Dziwani matenda a tsamba khumi ndi limodzi pa foni ndikusunga mbiri ya chomera chilichonse.'
                  : 'Detect 11 leaf conditions locally and keep a private log of every plant.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onPrimaryContainer.withValues(alpha: 0.85),
              ),
            ),
            const SizedBox(height: AppConstants.spaceMd),
            PrimaryButton(
              label: l10n.t('start_detection'),
              icon: Icons.camera_alt_rounded,
              onPressed: onStartScan,
            ),
          ],
        ),
      ),
    );
  }
}

/// Displays one count in the dashboard's field summary.
class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  /// Creates a metric tile with its label, count, and semantic icon color.
  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  /// Builds the compact statistic card.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final visibleColor = AppColors.statusColor(color, theme.brightness);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: visibleColor),
            const SizedBox(height: 8),
            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: theme.textTheme.bodySmall,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
