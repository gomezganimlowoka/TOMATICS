import 'dart:async';

import 'package:flutter/material.dart';

import 'core/constants/app_constants.dart';
import 'core/localization/app_localizations.dart';
import 'core/theme/app_theme.dart';
import 'repositories/auth_repository.dart';
import 'repositories/scan_repository.dart';
import 'screens/login_screen.dart';
import 'screens/splash_screen.dart';

/// Initializes Flutter bindings and starts the Tomatic application.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TomaticApp());
}

/// Root application widget with injectable repositories for tests.
class TomaticApp extends StatefulWidget {
  final ScanRepository? repository;
  final AuthRepository? authRepository;
  final Widget? home;

  const TomaticApp({
    super.key,
    this.repository,
    this.authRepository,
    this.home,
  });

  /// Creates the state that manages app-wide session activity.
  @override
  State<TomaticApp> createState() => _TomaticAppState();
}

/// Coordinates app navigation, theme updates, and signed-in session expiry.
class _TomaticAppState extends State<TomaticApp> with WidgetsBindingObserver {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  Timer? _inactivityTimer;
  DateTime? _pausedAt;
  DateTime _lastRecordedActivity = DateTime.now();

  /// The app's injected scan repository or its shared instance.
  ScanRepository get _repo => widget.repository ?? ScanRepository.instance;

  /// The app's injected authentication repository or its shared instance.
  AuthRepository get _authRepo =>
      widget.authRepository ?? AuthRepository.instance;

  /// Registers for lifecycle changes and starts observing app state.
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  /// Removes lifecycle observation and cancels the session timer.
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _inactivityTimer?.cancel();
    super.dispose();
  }

  /// Pauses or restores the inactivity timer as the app enters lifecycle states.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.inactive) {
      _pausedAt = DateTime.now();
      _inactivityTimer?.cancel();
      return;
    }

    if (state == AppLifecycleState.resumed) {
      final pausedAt = _pausedAt;
      _pausedAt = null;
      if (pausedAt != null &&
          DateTime.now().difference(pausedAt) >=
              AuthRepository.sessionInactivityTimeout) {
        _expireSession();
        return;
      }
      _resetInactivityTimer();
    }
  }

  /// Extends the signed-in session after user interaction.
  void _recordActivity() {
    if (!_authRepo.isSignedIn) return;
    _resetInactivityTimer();

    final now = DateTime.now();
    if (now.difference(_lastRecordedActivity) >= const Duration(seconds: 30)) {
      _lastRecordedActivity = now;
      _authRepo.touchSession();
    }
  }

  /// Restarts the idle timeout and persists activity when needed.
  void _resetInactivityTimer() {
    _inactivityTimer?.cancel();
    if (!_authRepo.isSignedIn) return;
    _ensurePersistedActivity();
    _inactivityTimer = Timer(
      AuthRepository.sessionInactivityTimeout,
      _expireSession,
    );
  }

  /// Persists activity at most once per 30 seconds.
  void _ensurePersistedActivity() {
    final now = DateTime.now();
    if (now.difference(_lastRecordedActivity) >= const Duration(seconds: 30)) {
      _lastRecordedActivity = now;
      _authRepo.touchSession();
    }
  }

  /// Signs out an idle user and returns navigation to the login screen.
  Future<void> _expireSession() async {
    _inactivityTimer?.cancel();
    _inactivityTimer = null;
    if (!_authRepo.isSignedIn) return;

    await _authRepo.logout();
    if (!mounted) return;
    _navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => LoginScreen(
          repository: _repo,
          authRepository: _authRepo,
        ),
      ),
      (_) => false,
    );
  }

  /// Builds the app shell and propagates repository changes to the UI.
  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _recordActivity(),
      child: ListenableBuilder(
        listenable: Listenable.merge([_repo, _authRepo]),
        builder: (context, _) {
          if (_authRepo.isSignedIn && _inactivityTimer == null) {
            _resetInactivityTimer();
          } else if (!_authRepo.isSignedIn) {
            _inactivityTimer?.cancel();
            _inactivityTimer = null;
          }
          return MaterialApp(
            navigatorKey: _navigatorKey,
            title: AppConstants.appName,
            locale: const Locale('en'),
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: _repo.themeMode,
            themeAnimationDuration: Duration.zero,
            builder: (context, child) => AppLanguageScope(
              languageCode: _repo.languageCode,
              child: child ?? const SizedBox.shrink(),
            ),
            home: widget.home ??
                SplashScreen(
                  repository: _repo,
                  authRepository: _authRepo,
                ),
          );
        },
      ),
    );
  }
}
