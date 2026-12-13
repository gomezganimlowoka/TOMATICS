import 'package:flutter/material.dart';

import '../core/constants/app_constants.dart';
import '../core/localization/app_localizations.dart';
import '../repositories/auth_repository.dart';
import '../repositories/scan_repository.dart';
import 'landing_screen.dart';
import 'login_screen.dart';

/// Material 3 Settings & About screen managing account session, local storage
/// preferences, theme mode, scan history cleanup, and model/app information.
class AboutScreen extends StatelessWidget {
  final ScanRepository? repository;
  final AuthRepository? authRepository;

  /// Creates settings with optional repositories for dependency injection.
  const AboutScreen({
    super.key,
    this.repository,
    this.authRepository,
  });

  /// Confirms and performs sign-out, then replaces navigation with login.
  Future<void> _confirmSignOut(
    BuildContext context,
    ScanRepository repo,
    AuthRepository authRepo,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out of Tomatic?'),
        content: const Text(
          'Your saved scans and account details stay stored safely on this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await authRepo.logout();
      if (!context.mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => LoginScreen(
            repository: repo,
            authRepository: authRepo,
          ),
        ),
        (_) => false,
      );
    }
  }

  /// Confirms permanent removal of all saved scans and their image files.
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

  /// Builds account, preference, storage, and app-information settings.
  @override
  Widget build(BuildContext context) {
    final repo = repository ?? ScanRepository.instance;
    final authRepo = authRepository ?? AuthRepository.instance;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('settings_about')),
        scrolledUnderElevation: 0,
        actions: [
          IconButton(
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
        ],
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([repo, authRepo]),
        builder: (context, _) {
          final scanCount = repo.scans.length;
          final user = authRepo.currentUser;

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
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(AppConstants.spaceLg),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        scheme.primaryContainer,
                        scheme.primaryContainer.withValues(alpha: 0.62),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                    border: Border.all(
                      color: scheme.primary.withValues(alpha: 0.12),
                    ),
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: scheme.surface,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: scheme.shadow.withValues(alpha: 0.10),
                              blurRadius: 18,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            'assets/images/happy.png',
                            width: 78,
                            height: 78,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        AppConstants.appName,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: scheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'AI-powered tomato disease detection',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onPrimaryContainer,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppConstants.spaceLg),
                const _SectionHeader(title: 'Account'),
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Padding(
                    padding: const EdgeInsets.all(AppConstants.spaceMd),
                    child: user != null
                        ? Row(
                            children: [
                              CircleAvatar(
                                radius: 26,
                                backgroundColor: scheme.primaryContainer,
                                foregroundColor: scheme.onPrimaryContainer,
                                child: Text(
                                  user.initials,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    color: scheme.onPrimaryContainer,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      user.fullName,
                                      style: theme.textTheme.titleMedium,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      user.email,
                                      style: theme.textTheme.bodySmall,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    if (user.farmName != null) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        user.farmName!,
                                        style:
                                            theme.textTheme.bodySmall?.copyWith(
                                          color: scheme.primary,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () =>
                                    _confirmSignOut(context, repo, authRepo),
                                icon:
                                    const Icon(Icons.logout_rounded, size: 18),
                                label: const Text('Sign Out'),
                                style: TextButton.styleFrom(
                                  foregroundColor: scheme.error,
                                ),
                              ),
                            ],
                          )
                        : ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: scheme.primaryContainer,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                Icons.person_outline_rounded,
                                color: scheme.onPrimaryContainer,
                              ),
                            ),
                            title: const Text('Not signed in'),
                            subtitle: const Text(
                              'Sign in or register a local grower account',
                            ),
                            trailing: TextButton(
                              onPressed: () {
                                Navigator.of(context).pushAndRemoveUntil(
                                  MaterialPageRoute(
                                    builder: (_) => LoginScreen(
                                      repository: repo,
                                      authRepository: authRepo,
                                    ),
                                  ),
                                  (_) => false,
                                );
                              },
                              child: const Text('Sign In'),
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: AppConstants.spaceLg),
                const _SectionHeader(title: 'Preferences & Local Storage'),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppConstants.spaceMd),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: scheme.primaryContainer,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.translate_rounded,
                                size: 19,
                                color: scheme.onPrimaryContainer,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              l10n.t('language'),
                              style: theme.textTheme.titleSmall,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: SegmentedButton<String>(
                            segments: [
                              ButtonSegment(
                                value: 'en',
                                label: Text(l10n.t('english')),
                              ),
                              ButtonSegment(
                                value: 'ny',
                                label: Text(l10n.t('chichewa')),
                              ),
                            ],
                            selected: {repo.languageCode},
                            onSelectionChanged: (selection) {
                              repo.setLanguageCode(selection.first);
                            },
                          ),
                        ),
                        const SizedBox(height: 12),
                        Divider(color: scheme.outlineVariant),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Auto-save scans'),
                          subtitle: const Text(
                            'Store each leaf diagnosis locally in SQLite',
                          ),
                          value: repo.autoSaveScans,
                          onChanged: repo.setAutoSaveScans,
                        ),
                        Divider(color: scheme.outlineVariant),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: scheme.surfaceContainer,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.storage_rounded,
                              color: scheme.onSurfaceVariant,
                            ),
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
                        Divider(color: scheme.outlineVariant),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: scheme.surfaceContainer,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.waving_hand_outlined,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          title: const Text('Replay introduction'),
                          subtitle: const Text(
                            'View the 3-step onboarding walkthrough again',
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () {
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute(
                                builder: (_) => LandingScreen(
                                  repository: repo,
                                  authRepository: authRepo,
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppConstants.spaceLg),
                const _SectionHeader(title: 'How It Works'),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppConstants.spaceMd),
                    child: Column(
                      children: [
                        const _HowItWorksRow(
                          icon: Icons.camera_alt_outlined,
                          title: 'Capture or upload',
                          description:
                              'Take a photo of a tomato leaf or pick one from your gallery.',
                        ),
                        Divider(
                          height: 32,
                          color: scheme.outlineVariant,
                        ),
                        const _HowItWorksRow(
                          icon: Icons.biotech_outlined,
                          title: 'On-device AI analysis',
                          description:
                              'MobileNetV2 runs offline on your device across 12 classes.',
                        ),
                        Divider(
                          height: 32,
                          color: scheme.outlineVariant,
                        ),
                        const _HowItWorksRow(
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
                  color: scheme.secondaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(AppConstants.spaceLg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: scheme.onSecondaryContainer.withValues(
                                  alpha: 0.10,
                                ),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.eco_outlined,
                                color: scheme.onSecondaryContainer,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'Our mission',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: scheme.onSecondaryContainer,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Tomatic helps farmers and gardeners identify tomato plant diseases '
                          'early using offline AI image analysis so growers can act fast, '
                          'reduce crop loss, and protect their harvest.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSecondaryContainer,
                            height: 1.55,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.surface.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'App v${AppConstants.appVersion}  •  Model ${AppConstants.modelVersion}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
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

/// Displays a consistent heading above a settings section.
class _SectionHeader extends StatelessWidget {
  final String title;

  /// Creates a section heading with the supplied title.
  const _SectionHeader({required this.title});

  /// Builds the styled settings heading.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppConstants.spaceSm),
      child: Text(
        title,
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Presents one illustrated explanation row in the app information section.
class _HowItWorksRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  /// Creates an explainer row from its icon, title, and description.
  const _HowItWorksRow({
    required this.icon,
    required this.title,
    required this.description,
  });

  /// Builds the icon and explanatory text in a horizontal row.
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
