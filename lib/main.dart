import 'package:flutter/material.dart';

import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'repositories/scan_repository.dart';
import 'screens/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TomaticApp());
}

class TomaticApp extends StatelessWidget {
  final ScanRepository? repository;
  final Widget? home;

  const TomaticApp({
    super.key,
    this.repository,
    this.home,
  });

  @override
  Widget build(BuildContext context) {
    final repo = repository ?? ScanRepository.instance;

    return ListenableBuilder(
      listenable: repo,
      builder: (context, _) {
        return MaterialApp(
          title: AppConstants.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: repo.themeMode,
          home: home ?? SplashScreen(repository: repo),
        );
      },
    );
  }
}
