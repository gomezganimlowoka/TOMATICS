import 'package:flutter/material.dart';

import '../core/constants/app_constants.dart';
import '../repositories/scan_repository.dart';
import 'landing_screen.dart';

/// Material 3 Settings & About screen managing local storage preferences,
/// theme mode, scan history cleanup, and model/app information.
class AboutScreen extends StatelessWidget {
  final ScanRepository? repository;

  const AboutScreen({super.key, this.repository});

  Future<void> _confirmClearHistory(
    BuildContext context,
    ScanRepository repo,
  ) async {
    final count = repo.scans.length;
    if (count == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Scan history is already empty')),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear all scan history?'),
        content: Text(
          'This will permanently delete $count saved scan${count == 1 ? '' : 's'} '
          'and their locally stored photos.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await repo.clearHistory();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All local scan history cleared')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = repository ?? ScanRepository.instance;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings & About'),
      ),
      body: ListenableBuilder(
        listenable: repo,
        builder: (context, _) {
          final scanCount = repo.scans.length;

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.spaceLg,
              AppConstants.spaceSm,
              AppConstants.spaceLg,
              AppConstants.spaceXl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Brand header
                Center(
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          shape: BoxShape.circle,
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            'assets/images/happy.png',
                            width: 84,
                            height: 84,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        AppConstants.appName,
                        style: theme.textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'AI-powered tomato disease detection',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppConstants.spaceLg),

                Text(
                  'Preferences & Local Storage',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: AppConstants.spaceSm),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppConstants.spaceMd),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Appearance',
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: SegmentedButton<ThemeMode>(
                            segments: const [
                              ButtonSegment(
                                value: ThemeMode.system,
                                label: Text('System'),
                                icon: Icon(Icons.brightness_auto_outlined),
                              ),
                              ButtonSegment(
                                value: ThemeMode.light,
                                label: Text('Light'),
                                icon: Icon(Icons.light_mode_outlined),
                              ),
                              ButtonSegment(
                                value: ThemeMode.dark,
                                label: Text('Dark'),
                                icon: Icon(Icons.dark_mode_outlined),
                              ),
                            ],
                            selected: {repo.themeMode},
                            onSelectionChanged: (selection) {
                              repo.setThemeMode(selection.first);
                            },
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Divider(),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Auto-save scans'),
                          subtitle: const Text(
                            'Store each leaf diagnosis locally in SQLite',
                          ),
                          value: repo.autoSaveScans,
                          onChanged: repo.setAutoSaveScans,
                        ),
                        const Divider(),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            Icons.storage_rounded,
                            color: scheme.primary,
                          ),
                          title: const Text('Local scan records'),
                          subtitle: Text(
                            '$scanCount scan${scanCount == 1 ? '' : 's'} stored offline',
                          ),
                          trailing: TextButton(
                            onPressed: scanCount == 0
                                ? null
                                : () => _confirmClearHistory(context, repo),
                            child: Text(
                              'Clear',
                              style: TextStyle(
                                color: scanCount == 0
                                    ? scheme.onSurfaceVariant
                                    : scheme.error,
                              ),
                            ),
                          ),
                        ),
                        const Divider(),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            Icons.waving_hand_outlined,
                            color: scheme.primary,
                          ),
                          title: const Text('Replay introduction'),
                          subtitle: const Text(
                            'View the 3-step onboarding walkthrough again',
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () {
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute(
                                builder: (_) => LandingScreen(repository: repo),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: AppConstants.spaceLg),

                Text('How it works', style: theme.textTheme.titleMedium),
                const SizedBox(height: AppConstants.spaceSm),
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(AppConstants.spaceMd),
                    child: Column(
                      children: [
                        _HowItWorksRow(
                          icon: Icons.camera_alt_outlined,
                          title: 'Capture or upload',
                          description:
                              'Take a photo of a tomato leaf or pick one from your gallery.',
                        ),
                        Divider(height: 24),
                        _HowItWorksRow(
                          icon: Icons.biotech_outlined,
                          title: 'On-device AI analysis',
                          description:
                              'MobileNetV2 runs offline on your device across 12 classes.',
                        ),
                        Divider(height: 24),
                        _HowItWorksRow(
                          icon: Icons.fact_check_outlined,
                          title: 'Log & manage locally',
                          description:
                              'Keep plant tags, field notes, and resolution status offline.',
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: AppConstants.spaceLg),

                Card(
                  color: scheme.surfaceContainerLow,
                  child: Padding(
                    padding: const EdgeInsets.all(AppConstants.spaceMd),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Our mission', style: theme.textTheme.titleSmall),
                        const SizedBox(height: 6),
                        Text(
                          'Tomatic helps farmers and gardeners identify tomato plant diseases '
                          'early using offline AI image analysis so growers can act fast, '
                          'reduce crop loss, and protect their harvest.',
                          style: theme.textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'App v${AppConstants.appVersion} • Model ${AppConstants.modelVersion}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _HowItWorksRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const _HowItWorksRow({
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: scheme.secondaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 20, color: scheme.onSecondaryContainer),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleSmall),
              const SizedBox(height: 2),
              Text(description, style: theme.textTheme.bodyMedium),
            ],
          ),
        ),
      ],
    );
  }
}
