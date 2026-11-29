import 'package:flutter/material.dart';

import '../repositories/scan_repository.dart';
import 'about_screen.dart';
import 'guide_screen.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'prediction_screen.dart';

/// Root Material 3 navigation shell hosting the 5 primary tabs.
class MainScreen extends StatefulWidget {
  final ScanRepository? repository;
  final int initialIndex;

  const MainScreen({
    super.key,
    this.repository,
    this.initialIndex = 0,
  });

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  late int _selectedIndex;

  ScanRepository get _repo => widget.repository ?? ScanRepository.instance;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
  }

  void _selectTab(int index) {
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeScreen(
        repository: _repo,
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
      AboutScreen(repository: _repo),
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
              const NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Home',
              ),
              const NavigationDestination(
                icon: Icon(Icons.document_scanner_outlined),
                selectedIcon: Icon(Icons.document_scanner_rounded),
                label: 'Scan',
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
                label: 'History',
              ),
              const NavigationDestination(
                icon: Icon(Icons.menu_book_outlined),
                selectedIcon: Icon(Icons.menu_book_rounded),
                label: 'Guide',
              ),
              const NavigationDestination(
                icon: Icon(Icons.tune_outlined),
                selectedIcon: Icon(Icons.tune_rounded),
                label: 'Settings',
              ),
            ],
          ),
        );
      },
    );
  }
}
