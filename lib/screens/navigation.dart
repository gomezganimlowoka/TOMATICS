import 'package:flutter/material.dart';

import '../repositories/auth_repository.dart';
import '../repositories/scan_repository.dart';
import '../core/localization/app_localizations.dart';
import 'about_screen.dart';
import 'guide_screen.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'prediction_screen.dart';
import 'weather_screen.dart';

/// Root Material 3 navigation shell hosting the primary tabs.
class MainScreen extends StatefulWidget {
  final ScanRepository? repository;
  final AuthRepository? authRepository;
  final int initialIndex;

  /// Creates the tab shell with optional repositories and initial selection.
  const MainScreen({
    super.key,
    this.repository,
    this.authRepository,
    this.initialIndex = 0,
  });

  /// Creates state for tab selection and repository-backed screens.
  @override
  State<MainScreen> createState() => _MainScreenState();
}

/// Maintains the selected tab and assembles the app's primary screens.
class _MainScreenState extends State<MainScreen> {
  late int _selectedIndex;

  /// The injected scan repository or the app-wide instance.
  ScanRepository get _repo => widget.repository ?? ScanRepository.instance;

  /// The injected auth repository or the app-wide instance.
  AuthRepository get _authRepo =>
      widget.authRepository ?? AuthRepository.instance;

  /// Starts with the tab requested by the caller.
  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
  }

  /// Switches the navigation bar and visible screen to [index].
  void _selectTab(int index) {
    setState(() => _selectedIndex = index);
  }

  /// Builds the persistent tab stack and bottom navigation destinations.
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final screens = [
      HomeScreen(
        repository: _repo,
        authRepository: _authRepo,
        onNavigateToTab: _selectTab,
      ),
      PredictionScreen(
        repository: _repo,
        onNavigateToHistory: () => _selectTab(2),
      ),
      HistoryScreen(
        repository: _repo,
        onStartScan: () => _selectTab(1),
      ),
      const GuideScreen(),
      WeatherScreen(isActive: _selectedIndex == 4),
      AboutScreen(
        repository: _repo,
        authRepository: _authRepo,
      ),
    ];

    return ListenableBuilder(
      listenable: _repo,
      builder: (context, _) {
        final activeIssues = _repo.stats.activeIssueCount;

        return Scaffold(
          body: IndexedStack(
            index: _selectedIndex,
            children: screens,
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: _selectTab,
            animationDuration: const Duration(milliseconds: 350),
            destinations: [
              NavigationDestination(
                icon: const Icon(Icons.home_outlined),
                selectedIcon: const Icon(Icons.home_rounded),
                label: l10n.t('home'),
              ),
              NavigationDestination(
                icon: const Icon(Icons.document_scanner_outlined),
                selectedIcon: const Icon(Icons.document_scanner_rounded),
                label: l10n.t('scan'),
              ),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: activeIssues > 0,
                  label: Text('$activeIssues'),
                  child: const Icon(Icons.history_outlined),
                ),
                selectedIcon: Badge(
                  isLabelVisible: activeIssues > 0,
                  label: Text('$activeIssues'),
                  child: const Icon(Icons.history_rounded),
                ),
                label: l10n.t('history'),
              ),
              NavigationDestination(
                icon: const Icon(Icons.menu_book_outlined),
                selectedIcon: const Icon(Icons.menu_book_rounded),
                label: l10n.t('guide'),
              ),
              NavigationDestination(
                icon: const Icon(Icons.cloud_outlined),
                selectedIcon: const Icon(Icons.cloud_rounded),
                label: l10n.t('weather'),
              ),
              NavigationDestination(
                icon: const Icon(Icons.tune_outlined),
                selectedIcon: const Icon(Icons.tune_rounded),
                label: l10n.t('settings'),
              ),
            ],
          ),
        );
      },
    );
  }
}
