import 'package:flutter/material.dart';

import '../core/constants/app_constants.dart';
import '../core/localization/app_localizations.dart';
import '../repositories/auth_repository.dart';
import '../repositories/scan_repository.dart';
import '../widgets/app_buttons.dart';
import 'login_screen.dart';
import 'navigation.dart';

/// Content data for one page in the onboarding carousel.
class _OnboardPage {
  final String imageAsset;
  final String title;
  final String description;

  /// Creates a page from an image asset, title, and explanatory text.
  const _OnboardPage({
    required this.imageAsset,
    required this.title,
    required this.description,
  });
}

/// Introduces the app in 3 swipeable Material 3 pages and persists completion
/// so returning growers jump directly into the main workspace.
class LandingScreen extends StatefulWidget {
  final ScanRepository? repository;
  final AuthRepository? authRepository;

  /// Creates onboarding with optional repositories for test injection.
  const LandingScreen({
    super.key,
    this.repository,
    this.authRepository,
  });

  /// Creates state for onboarding page navigation.
  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> {
  final PageController _pageController = PageController();
  int _index = 0;

  static const List<_OnboardPage> _pages = [
    _OnboardPage(
      imageAsset: 'assets/images/Camera.png',
      title: 'Snap a photo of any leaf',
      description:
          'Use your camera or pick an existing photo of a tomato plant leaf to get started.',
    ),
    _OnboardPage(
      imageAsset: 'assets/images/AI.png',
      title: 'On-device AI detection',
      description:
          'A lightweight model analyzes the leaf right on your phone — fast, private, and offline.',
    ),
    _OnboardPage(
      imageAsset: 'assets/images/results.png',
      title: 'Track & manage over time',
      description:
          'Save diagnoses locally with plant tags and field notes to monitor recovery across seasons.',
    ),
  ];

  /// Persists onboarding completion and routes to login or the main app.
  Future<void> _finishOnboarding() async {
    final repo = widget.repository ?? ScanRepository.instance;
    final authRepo = widget.authRepository ?? AuthRepository.instance;
    await repo.setOnboardingCompleted(true);
    await authRepo.initialize();
    if (!mounted) return;

    final nextScreen = authRepo.isSignedIn
        ? MainScreen(repository: repo, authRepository: authRepo)
        : LoginScreen(repository: repo, authRepository: authRepo);

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => nextScreen),
    );
  }

  /// Advances to the next page or finishes onboarding on the final page.
  void _next() {
    if (_index == _pages.length - 1) {
      _finishOnboarding();
    } else {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    }
  }

  /// Releases the page controller when onboarding closes.
  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  /// Builds the swipeable onboarding pages and progress controls.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isLast = _index == _pages.length - 1;
    final repo = widget.repository ?? ScanRepository.instance;
    final l10n = AppLocalizations.of(context);
    final selectedCode = repo.languageCode;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.spaceMd),
                child: TextButton(
                  onPressed: _finishOnboarding,
                  child: Text(l10n.t('skip')),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppConstants.spaceLg,
                0,
                AppConstants.spaceLg,
                AppConstants.spaceSm,
              ),
              child: Column(
                children: [
                  Text(
                    l10n.t('choose_language'),
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<String>(
                    segments: [
                      ButtonSegment(
                        value: 'en',
                        label: Text(l10n.t('english')),
                        icon: const Icon(Icons.language_rounded),
                      ),
                      ButtonSegment(
                        value: 'ny',
                        label: Text(l10n.t('chichewa')),
                        icon: const Icon(Icons.translate_rounded),
                      ),
                    ],
                    selected: {selectedCode},
                    onSelectionChanged: (selection) async {
                      await repo.setLanguageCode(selection.first);
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (context, i) {
                  final page = _pages[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppConstants.spaceXl,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 164,
                          height: 164,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(24),
                            child: Container(
                              decoration: BoxDecoration(
                                color: scheme.primaryContainer,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: scheme.primary.withValues(alpha: 0.16),
                                  width: 2,
                                ),
                              ),
                              padding: const EdgeInsets.all(16),
                              child: Image.asset(
                                page.imageAsset,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppConstants.spaceXl),
                        Text(
                          page.title == _pages[0].title
                              ? l10n.t('snap_title')
                              : page.title == _pages[1].title
                                  ? l10n.t('ai_title')
                                  : l10n.t('track_title'),
                          style: theme.textTheme.headlineMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppConstants.spaceSm),
                        Text(
                          page.description == _pages[0].description
                              ? l10n.t('snap_description')
                              : page.description == _pages[1].description
                                  ? l10n.t('ai_description')
                                  : l10n.t('track_description'),
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_pages.length, (i) {
                final active = i == _index;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: active ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: active ? scheme.primary : scheme.outlineVariant,
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),
            Padding(
              padding: const EdgeInsets.all(AppConstants.spaceLg),
              child: PrimaryButton(
                label: l10n.t(isLast ? 'get_started' : 'next'),
                icon: isLast ? Icons.arrow_forward_rounded : null,
                onPressed: _next,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
