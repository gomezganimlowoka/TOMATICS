import 'package:flutter/material.dart';

import '../core/constants/app_constants.dart';
import '../repositories/scan_repository.dart';
import '../widgets/app_buttons.dart';
import 'navigation.dart';

class _OnboardPage {
  final IconData icon;
  final String imagePath;
  final String title;
  final String description;

  const _OnboardPage({
    required this.icon,
    required this.imagePath,
    required this.title,
    required this.description,
  });
}

/// Introduces the app in 3 swipeable Material 3 pages and persists completion
/// so returning growers jump directly into the main workspace.
class LandingScreen extends StatefulWidget {
  final ScanRepository? repository;

  const LandingScreen({super.key, this.repository});

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> {
  final PageController _pageController = PageController();
  int _index = 0;

  static const List<_OnboardPage> _pages = [
    _OnboardPage(
      imagePath: 'assets/images/Camera.png',
      icon: Icons.camera_alt_outlined,
      title: 'Snap a photo of any leaf',
      description:
          'Use your camera or pick an existing photo of a tomato plant leaf to get started.',
    ),
    _OnboardPage(
      imagePath: 'assets/images/AI.png',
      icon: Icons.smart_toy_outlined,
      title: 'On-device AI detection',
      description:
          'A lightweight model analyzes the leaf right on your phone — fast, private, and offline.',
    ),
    _OnboardPage(
      imagePath: 'assets/images/result.png',
      icon: Icons.history_rounded,
      title: 'Track & manage over time',
      description:
          'Save diagnoses locally with plant tags and field notes to monitor recovery across seasons.',
    ),
  ];

  Future<void> _finishOnboarding() async {
    final repo = widget.repository ?? ScanRepository.instance;
    await repo.setOnboardingCompleted(true);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => MainScreen(repository: repo)),
    );
  }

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

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isLast = _index == _pages.length - 1;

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
                  child: const Text('Skip'),
                ),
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
                        Container(
                          width: 156,
                          height: 156,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: scheme.primaryContainer,
                            shape: BoxShape.circle,
                          ),
                          child: Image.asset(
                            page.imagePath,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => Icon(
                              page.icon,
                              size: 56,
                              color: scheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppConstants.spaceXl),
                        Text(
                          page.title,
                          style: theme.textTheme.headlineMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: AppConstants.spaceSm),
                        Text(
                          page.description,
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
                label: isLast ? 'Get Started' : 'Next',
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
