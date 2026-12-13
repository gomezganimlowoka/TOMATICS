import 'dart:io';

import 'package:flutter/material.dart';

import '../core/constants/app_constants.dart';
import '../models/prediction_result.dart';
import '../models/scan_record.dart';
import '../models/scan_stats.dart';
import '../services/image_storage_service.dart';
import '../services/local_database_service.dart';
import '../services/preferences_service.dart';

/// Single source of truth for locally persisted scans and user preferences.
/// Notifies listening screens whenever scans or settings change.
class ScanRepository extends ChangeNotifier {
  /// Creates the repository with injectable local storage services.
  ScanRepository({
    LocalDatabaseService? databaseService,
    ImageStorageService? imageStorageService,
    PreferencesService? preferencesService,
  })  : _db = databaseService ?? LocalDatabaseService.instance,
        _images = imageStorageService ?? ImageStorageService.instance,
        _prefs = preferencesService ?? PreferencesService.instance;

  static final ScanRepository instance = ScanRepository();

  final LocalDatabaseService _db;
  final ImageStorageService _images;
  final PreferencesService _prefs;

  List<ScanRecord> _scans = [];
  bool _isInitialized = false;
  bool _isLoading = false;
  ThemeMode _themeMode = ThemeMode.system;
  bool _autoSaveScans = true;
  bool _onboardingCompleted = false;
  String _languageCode = 'en';

  /// Returns an immutable view of all loaded scan records.
  List<ScanRecord> get scans => List.unmodifiable(_scans);

  /// Computes dashboard counts from the currently loaded records.
  ScanStats get stats => ScanStats.fromRecords(_scans);

  /// Whether initial preferences and scan records have been loaded.
  bool get isInitialized => _isInitialized;

  /// Whether repository initialization is currently in progress.
  bool get isLoading => _isLoading;

  /// The selected app-wide theme mode.
  ThemeMode get themeMode => _themeMode;

  /// Whether newly analyzed scans should be saved automatically.
  bool get autoSaveScans => _autoSaveScans;

  /// Whether the introductory onboarding flow has been completed.
  bool get onboardingCompleted => _onboardingCompleted;

  /// The active UI language code ('en' or 'ny').
  String get languageCode => _languageCode;

  /// Returns the newest three scans for the home screen.
  List<ScanRecord> get recentScans => _scans.take(3).toList(growable: false);

  /// Loads preferences and all saved scan records from local storage.
  Future<void> initialize() async {
    if (_isInitialized) return;
    _isLoading = true;
    try {
      _onboardingCompleted = await _prefs.isOnboardingCompleted();
      _themeMode = await _prefs.getThemeMode();
      _autoSaveScans = await _prefs.isAutoSaveScansEnabled();
      _languageCode = await _prefs.getLanguageCode();
      _scans = await _db.getAllScans();
      _isInitialized = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Reloads scans from SQLite and notifies screens of the new list.
  Future<void> refreshScans() async {
    _scans = await _db.getAllScans();
    notifyListeners();
  }

  /// Persists a new leaf scan (both durable image copy and SQLite record).
  Future<ScanRecord> saveScan({
    required File imageFile,
    required List<PredictionResult> predictions,
    String? plantName,
    String? notes,
  }) async {
    final now = DateTime.now();
    final id = '${now.microsecondsSinceEpoch}';
    final persistedImagePath = await _images.persistScanImage(imageFile, id);
    final top = predictions.isNotEmpty
        ? predictions.first
        : const PredictionResult(label: 'Unknown', confidence: 0.0);

    final trimmedPlant = plantName?.trim();
    final trimmedNotes = notes?.trim();

    final record = ScanRecord(
      id: id,
      imagePath: persistedImagePath,
      topLabel: top.label,
      topConfidence: top.confidence,
      predictions: predictions,
      plantName: (trimmedPlant != null && trimmedPlant.isNotEmpty)
          ? trimmedPlant
          : null,
      notes: (trimmedNotes != null && trimmedNotes.isNotEmpty)
          ? trimmedNotes
          : null,
      modelVersion: AppConstants.modelVersion,
      createdAt: now,
      updatedAt: now,
    );

    await _db.insertScan(record);
    _scans = [record, ..._scans];
    notifyListeners();
    return record;
  }

  /// Updates editable metadata and status flags for one saved scan.
  Future<ScanRecord> updateScanDetails({
    required String id,
    String? plantName,
    String? notes,
    bool? isBookmarked,
    bool? isResolved,
  }) async {
    final index = _scans.indexWhere((s) => s.id == id);
    if (index == -1) {
      throw StateError('ScanRecord $id not found');
    }

    final existing = _scans[index];
    final cleanPlant = plantName?.trim();
    final cleanNotes = notes?.trim();

    final updated = existing.copyWith(
      plantName: plantName == null
          ? existing.plantName
          : (cleanPlant!.isEmpty ? null : cleanPlant),
      clearPlantName: plantName != null && cleanPlant!.isEmpty,
      notes: notes == null
          ? existing.notes
          : (cleanNotes!.isEmpty ? null : cleanNotes),
      clearNotes: notes != null && cleanNotes!.isEmpty,
      isBookmarked: isBookmarked ?? existing.isBookmarked,
      isResolved: isResolved ?? existing.isResolved,
      updatedAt: DateTime.now(),
    );

    await _db.updateScan(updated);
    final next = List<ScanRecord>.from(_scans);
    next[index] = updated;
    _scans = next;
    notifyListeners();
    return updated;
  }

  /// Flips the bookmark state for the scan with [id].
  Future<void> toggleBookmark(String id) async {
    final record = _scans.firstWhere((s) => s.id == id);
    await updateScanDetails(id: id, isBookmarked: !record.isBookmarked);
  }

  /// Flips the resolved state for the scan with [id].
  Future<void> toggleResolved(String id) async {
    final record = _scans.firstWhere((s) => s.id == id);
    await updateScanDetails(id: id, isResolved: !record.isResolved);
  }

  /// Deletes the scan row and its managed image, then refreshes listeners.
  Future<void> deleteScan(String id) async {
    final index = _scans.indexWhere((s) => s.id == id);
    if (index == -1) return;
    final target = _scans[index];

    await _db.deleteScan(id);
    await _images.deleteScanImage(target.imagePath);

    final next = List<ScanRecord>.from(_scans)..removeAt(index);
    _scans = next;
    notifyListeners();
  }

  /// Deletes every scan and associated image from local storage.
  Future<void> clearHistory() async {
    await _db.clearAllScans();
    await _images.clearAllImages();
    _scans = [];
    notifyListeners();
  }

  /// Updates and persists the app theme, notifying listeners on change.
  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    await _prefs.setThemeMode(mode);
  }

  /// Updates and persists whether new scan results are saved automatically.
  Future<void> setAutoSaveScans(bool enabled) async {
    if (_autoSaveScans == enabled) return;
    _autoSaveScans = enabled;
    await _prefs.setAutoSaveScansEnabled(enabled);
    notifyListeners();
  }

  /// Stores the onboarding state and refreshes listening screens.
  Future<void> setOnboardingCompleted(bool completed) async {
    _onboardingCompleted = completed;
    await _prefs.setOnboardingCompleted(completed);
    notifyListeners();
  }

  /// Updates and persists the app language.
  Future<void> setLanguageCode(String code) async {
    final normalized = code == 'ny' ? 'ny' : 'en';
    if (_languageCode == normalized) return;
    _languageCode = normalized;
    notifyListeners();
    await _prefs.setLanguageCode(normalized);
  }
}
