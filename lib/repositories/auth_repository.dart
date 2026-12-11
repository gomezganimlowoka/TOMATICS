import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import '../models/user_account.dart';
import '../services/local_database_service.dart';
import '../services/preferences_service.dart';

/// User-facing error thrown when registration or sign-in validation fails.
class AuthException implements Exception {
  final String message;

  /// Creates an authentication error with a message suitable for the UI.
  const AuthException(this.message);

  /// Returns the message presented to the account UI.
  @override
  String toString() => message;
}

/// Manages local user registration, credential verification, and persistent
/// sign-in sessions stored in SQLite and [PreferencesService].
class AuthRepository extends ChangeNotifier {
  /// Creates the repository with injectable persistence services for tests.
  AuthRepository({
    LocalDatabaseService? databaseService,
    PreferencesService? preferencesService,
  })  : _db = databaseService ?? LocalDatabaseService.instance,
        _prefs = preferencesService ?? PreferencesService.instance;

  static final AuthRepository instance = AuthRepository();

  static const int _hashIterations = 10000;
  static const Duration sessionInactivityTimeout = Duration(minutes: 5);
  static final RegExp _emailPattern = RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$');

  final LocalDatabaseService _db;
  final PreferencesService _prefs;

  UserAccount? _currentUser;
  bool _isInitialized = false;

  /// The currently signed-in local account, or null when signed out.
  UserAccount? get currentUser => _currentUser;

  /// Whether an account is currently active in this app instance.
  bool get isSignedIn => _currentUser != null;

  /// Whether startup session restoration has completed.
  bool get isInitialized => _isInitialized;

  /// Restores any active signed-in session from local storage.
  Future<void> initialize() async {
    if (_isInitialized) return;
    try {
      final userId = await _prefs.getCurrentUserId();
      if (userId != null) {
        final lastActivity = await _prefs.getSessionLastActivity();
        final expired = lastActivity != null &&
            DateTime.now().difference(lastActivity) >= sessionInactivityTimeout;

        if (expired) {
          await _prefs.setCurrentUserId(null);
          await _prefs.setSessionLastActivity(null);
        } else {
          final user = await _db.getUserById(userId);
          if (user != null) {
            _currentUser = user;
            if (lastActivity == null) {
              await touchSession();
            }
          } else {
            await _prefs.setCurrentUserId(null);
            await _prefs.setSessionLastActivity(null);
          }
        }
      }
      _isInitialized = true;
    } finally {
      notifyListeners();
    }
  }

  /// Registers a new local grower account and immediately signs them in.
  Future<UserAccount> register({
    required String fullName,
    required String email,
    required String password,
    String? farmName,
  }) async {
    final cleanName = fullName.trim();
    final cleanEmail = _normalizeEmail(email);
    final cleanFarm = farmName?.trim();

    if (cleanName.length < 2) {
      throw const AuthException('Please enter your full name.');
    }
    if (!_emailPattern.hasMatch(cleanEmail)) {
      throw const AuthException('Please enter a valid email address.');
    }
    if (password.length < 6) {
      throw const AuthException(
        'Password must be at least 6 characters long.',
      );
    }

    final existing = await _db.getUserAuthByEmail(cleanEmail);
    if (existing != null) {
      throw const AuthException(
        'An account with this email already exists. Please sign in.',
      );
    }

    final now = DateTime.now();
    final salt = _generateSalt();
    final hash = _hashPassword(password, salt);
    final account = UserAccount(
      id: _generateUserId(now),
      fullName: cleanName,
      email: cleanEmail,
      farmName: (cleanFarm != null && cleanFarm.isNotEmpty) ? cleanFarm : null,
      createdAt: now,
      updatedAt: now,
    );

    await _db.insertUser(
      account: account,
      passwordSalt: salt,
      passwordHash: hash,
    );
    await _prefs.setCurrentUserId(account.id);
    await touchSession();

    _currentUser = account;
    _isInitialized = true;
    notifyListeners();
    return account;
  }

  /// Verifies email and password against the local SQLite user store.
  Future<UserAccount> login({
    required String email,
    required String password,
  }) async {
    final cleanEmail = _normalizeEmail(email);

    if (!_emailPattern.hasMatch(cleanEmail)) {
      throw const AuthException('Please enter a valid email address.');
    }
    if (password.isEmpty) {
      throw const AuthException('Please enter your password.');
    }

    final stored = await _db.getUserAuthByEmail(cleanEmail);
    if (stored == null) {
      throw const AuthException('Invalid email or password.');
    }

    final candidateHash = _hashPassword(password, stored.passwordSalt);
    if (!_constantTimeEquals(candidateHash, stored.passwordHash)) {
      throw const AuthException('Invalid email or password.');
    }

    await _prefs.setCurrentUserId(stored.account.id);
    await touchSession();
    _currentUser = stored.account;
    _isInitialized = true;
    notifyListeners();
    return stored.account;
  }

  /// Signs out the active user while preserving their account and scan data.
  Future<void> logout() async {
    await _prefs.setCurrentUserId(null);
    await _prefs.setSessionLastActivity(null);
    _currentUser = null;
    notifyListeners();
  }

  /// Updates the persisted activity timestamp without changing auth state.
  Future<void> touchSession() async {
    await _prefs.setSessionLastActivity(DateTime.now());
  }

  /// Trims and lowercases email input before storage and comparison.
  static String _normalizeEmail(String email) => email.trim().toLowerCase();

  /// Creates a unique local account identifier using time and random bytes.
  static String _generateUserId(DateTime now) {
    final random = Random.secure();
    final suffix = List<int>.generate(4, (_) => random.nextInt(256))
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
    return 'usr_${now.microsecondsSinceEpoch}_$suffix';
  }

  /// Generates random salt bytes for password hashing.
  static String _generateSalt() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    return base64UrlEncode(bytes);
  }

  /// Hashes a password with its per-account salt and repeated SHA-256 rounds.
  static String _hashPassword(String password, String salt) {
    List<int> digest = utf8.encode('$salt:$password');
    for (var i = 0; i < _hashIterations; i++) {
      digest = sha256.convert(digest).bytes;
    }
    return base64UrlEncode(digest);
  }

  /// Compares hashes without exiting early when individual bytes differ.
  static bool _constantTimeEquals(String a, String b) {
    final bytesA = utf8.encode(a);
    final bytesB = utf8.encode(b);
    if (bytesA.length != bytesB.length) return false;
    var diff = 0;
    for (var i = 0; i < bytesA.length; i++) {
      diff |= bytesA[i] ^ bytesB[i];
    }
    return diff == 0;
  }
}
