import 'dart:async';

import 'package:flutter/material.dart';

import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'repositories/auth_repository.dart';
import 'repositories/scan_repository.dart';
import 'screens/login_screen.dart';
import 'screens/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TomaticApp());
}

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

  @override
  State<TomaticApp> createState() => _TomaticAppState();
}

class _TomaticAppState extends State<TomaticApp> with WidgetsBindingObserver {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  Timer? _inactivityTimer;
  DateTime? _pausedAt;
  DateTime _lastRecordedActivity = DateTime.now();

  ScanRepository get _repo => widget.repository ?? ScanRepository.instance;
  AuthRepository get _authRepo =>
      widget.authRepository ?? AuthRepository.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _inactivityTimer?.cancel();
    super.dispose();
  }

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

  void _recordActivity() {
    if (!_authRepo.isSignedIn) return;
    _resetInactivityTimer();

    final now = DateTime.now();
    if (now.difference(_lastRecordedActivity) >= const Duration(seconds: 30)) {
      _lastRecordedActivity = now;
      _authRepo.touchSession();
    }
  }

  void _resetInactivityTimer() {
    _inactivityTimer?.cancel();
    if (!_authRepo.isSignedIn) return;
    _ensurePersistedActivity();
    _inactivityTimer = Timer(
      AuthRepository.sessionInactivityTimeout,
      _expireSession,
    );
  }

  void _ensurePersistedActivity() {
    final now = DateTime.now();
    if (now.difference(_lastRecordedActivity) >= const Duration(seconds: 30)) {
      _lastRecordedActivity = now;
      _authRepo.touchSession();
    }
  }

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
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: _repo.themeMode,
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
