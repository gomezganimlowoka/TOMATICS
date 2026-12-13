import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stores lightweight user preferences locally via [SharedPreferences].
class PreferencesService {
  /// Creates a preference store, optionally using an injected test instance.
  PreferencesService({SharedPreferences? prefs}) : _prefs = prefs;

  static final PreferencesService instance = PreferencesService();

  static const String _keyOnboardingCompleted = 'onboarding_completed';
  static const String _keyThemeMode = 'theme_mode';
  static const String _keyAutoSaveScans = 'auto_save_scans';
  static const String _keyLanguageCode = 'language_code';
  static const String _keyCurrentUserId = 'current_user_id';
  static const String _keySessionActivity = 'session_last_activity';

  SharedPreferences? _prefs;

  /// Lazily obtains the platform preference store.
  Future<SharedPreferences> _getPrefs() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  /// Reads whether the user has completed the introduction flow.
  Future<bool> isOnboardingCompleted() async {
    final prefs = await _getPrefs();
    return prefs.getBool(_keyOnboardingCompleted) ?? false;
  }

  /// Persists the onboarding completion state.
  Future<void> setOnboardingCompleted(bool value) async {
    final prefs = await _getPrefs();
    await prefs.setBool(_keyOnboardingCompleted, value);
  }

  /// Reads the selected theme, defaulting to the system preference.
  Future<ThemeMode> getThemeMode() async {
    final prefs = await _getPrefs();
    final raw = prefs.getString(_keyThemeMode);
    return switch (raw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  /// Persists the selected light, dark, or system theme.
  Future<void> setThemeMode(ThemeMode mode) async {
    final prefs = await _getPrefs();
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await prefs.setString(_keyThemeMode, value);
  }

  /// Reads whether new scan results should be saved automatically.
  Future<bool> isAutoSaveScansEnabled() async {
    final prefs = await _getPrefs();
    return prefs.getBool(_keyAutoSaveScans) ?? true;
  }

  /// Persists the automatic scan-saving preference.
  Future<void> setAutoSaveScansEnabled(bool value) async {
    final prefs = await _getPrefs();
    await prefs.setBool(_keyAutoSaveScans, value);
  }

  /// Reads the selected UI language, defaulting to English.
  Future<String> getLanguageCode() async {
    final prefs = await _getPrefs();
    final code = prefs.getString(_keyLanguageCode);
    return code == 'ny' ? 'ny' : 'en';
  }

  /// Persists the selected UI language.
  Future<void> setLanguageCode(String code) async {
    final prefs = await _getPrefs();
    await prefs.setString(_keyLanguageCode, code == 'ny' ? 'ny' : 'en');
  }

  /// Reads the active local account identifier, if one is stored.
  Future<String?> getCurrentUserId() async {
    final prefs = await _getPrefs();
    final id = prefs.getString(_keyCurrentUserId);
    if (id == null || id.isEmpty) return null;
    return id;
  }

  /// Stores or clears the active local account identifier.
  Future<void> setCurrentUserId(String? userId) async {
    final prefs = await _getPrefs();
    if (userId == null || userId.isEmpty) {
      await prefs.remove(_keyCurrentUserId);
    } else {
      await prefs.setString(_keyCurrentUserId, userId);
    }
  }

  /// Reads the last persisted activity timestamp for session expiry.
  Future<DateTime?> getSessionLastActivity() async {
    final prefs = await _getPrefs();
    final millis = prefs.getInt(_keySessionActivity);
    return millis == null ? null : DateTime.fromMillisecondsSinceEpoch(millis);
  }

  /// Stores or clears the session activity timestamp.
  Future<void> setSessionLastActivity(DateTime? value) async {
    final prefs = await _getPrefs();
    if (value == null) {
      await prefs.remove(_keySessionActivity);
    } else {
      await prefs.setInt(
        _keySessionActivity,
        value.millisecondsSinceEpoch,
      );
    }
  }
}
