import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stores lightweight user preferences locally via [SharedPreferences].
class PreferencesService {
  PreferencesService({SharedPreferences? prefs}) : _prefs = prefs;

  static final PreferencesService instance = PreferencesService();

  static const String _keyOnboardingCompleted = 'onboarding_completed';
  static const String _keyThemeMode = 'theme_mode';
  static const String _keyAutoSaveScans = 'auto_save_scans';

  SharedPreferences? _prefs;

  Future<SharedPreferences> _getPrefs() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  Future<bool> isOnboardingCompleted() async {
    final prefs = await _getPrefs();
    return prefs.getBool(_keyOnboardingCompleted) ?? false;
  }

  Future<void> setOnboardingCompleted(bool value) async {
    final prefs = await _getPrefs();
    await prefs.setBool(_keyOnboardingCompleted, value);
  }

  Future<ThemeMode> getThemeMode() async {
    final prefs = await _getPrefs();
    final raw = prefs.getString(_keyThemeMode);
    return switch (raw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final prefs = await _getPrefs();
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await prefs.setString(_keyThemeMode, value);
  }

  Future<bool> isAutoSaveScansEnabled() async {
    final prefs = await _getPrefs();
    return prefs.getBool(_keyAutoSaveScans) ?? true;
  }

  Future<void> setAutoSaveScansEnabled(bool value) async {
    final prefs = await _getPrefs();
    await prefs.setBool(_keyAutoSaveScans, value);
  }
}
