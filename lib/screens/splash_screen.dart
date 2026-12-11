import 'package:flutter/material.dart';

import '../core/constants/app_constants.dart';
import '../repositories/auth_repository.dart';
import '../repositories/scan_repository.dart';
import '../services/tflite_service.dart';
import 'landing_screen.dart';
import 'login_screen.dart';
import 'navigation.dart';

/// Launch screen that preloads the TFLite model and initializes local storage
/// and user session before routing to [LandingScreen], [LoginScreen], or [MainScreen].
class SplashScreen extends StatefulWidget {
  final ScanRepository? repository;
  final AuthRepository? authRepository;

  /// Creates the launch screen with optional test repositories.
  const SplashScreen({
    super.key,
    this.repository,
    this.authRepository,
  });

  /// Creates animation and startup-routing state.
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;

  /// Starts the brand animation and initializes app services in parallel.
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

  /// Loads model, local data, and session before choosing the first screen.
  Future<void> _bootstrap() async {
    final repo = widget.repository ?? ScanRepository.instance;
    final authRepo = widget.authRepository ?? AuthRepository.instance;

    final results = await Future.wait([
      TfliteService.instance.loadModel(),
      repo.initialize(),
      authRepo.initialize(),
      Future<void>.delayed(const Duration(milliseconds: 1500)),
    ]);

    final modelLoaded = results.first as bool;
    if (!modelLoaded) {
      debugPrint('Tomatic: model preload failed; will retry on scan.');
    }

    if (!mounted) return;
    final Widget nextScreen;
    if (!repo.onboardingCompleted) {
      nextScreen = LandingScreen(
        repository: repo,
        authRepository: authRepo,
      );
    } else if (!authRepo.isSignedIn) {
      nextScreen = LoginScreen(
        repository: repo,
        authRepository: authRepo,
      );
    } else {
      nextScreen = MainScreen(
        repository: repo,
        authRepository: authRepo,
      );
    }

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

  /// Releases the splash animation controller.
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Builds the animated Tomatic launch screen.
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
