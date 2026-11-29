import 'package:flutter/material.dart';

import '../core/constants/app_constants.dart';
import '../repositories/scan_repository.dart';
import '../services/tflite_service.dart';
import 'landing_screen.dart';
import 'navigation.dart';

/// Launch screen that preloads the TFLite model and initializes local storage
/// before routing returning users to [MainScreen] or new users to [LandingScreen].
class SplashScreen extends StatefulWidget {
  final ScanRepository? repository;

  const SplashScreen({super.key, this.repository});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, 0.8, curve: Curves.easeOut),
    );
    _scaleAnimation = Tween<double>(begin: 0.82, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );

    _controller.forward();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final repo = widget.repository ?? ScanRepository.instance;

    final results = await Future.wait([
      TfliteService.instance.loadModel(),
      repo.initialize(),
      Future<void>.delayed(const Duration(milliseconds: 1500)),
    ]);

    final modelLoaded = results.first as bool;
    if (!modelLoaded) {
      debugPrint('Tomatic: model preload failed; will retry on scan.');
    }

    if (!mounted) return;
    final nextScreen = repo.onboardingCompleted
        ? MainScreen(repository: repo)
        : LandingScreen(repository: repo);

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (_, animation, __) => FadeTransition(
          opacity: animation,
          child: nextScreen,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      body: Center(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      'assets/images/happy.png',
                      width: 108,
                      height: 108,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  AppConstants.appName,
                  style: theme.textTheme.displaySmall,
                ),
                const SizedBox(height: 6),
                Text(
                  AppConstants.appTagline,
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
