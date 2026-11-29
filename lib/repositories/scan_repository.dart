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

  List<ScanRecord> get scans => List.unmodifiable(_scans);
  ScanStats get stats => ScanStats.fromRecords(_scans);
  bool get isInitialized => _isInitialized;
  bool get isLoading => _isLoading;
  ThemeMode get themeMode => _themeMode;
  bool get autoSaveScans => _autoSaveScans;
  bool get onboardingCompleted => _onboardingCompleted;

  List<ScanRecord> get recentScans => _scans.take(3).toList(growable: false);

  /// Loads preferences and all saved scan records from local storage.
  Future<void> initialize() async {
    if (_isInitialized) return;
    _isLoading = true;
    try {
      _onboardingCompleted = await _prefs.isOnboardingCompleted();
      _themeMode = await _prefs.getThemeMode();
      _autoSaveScans = await _prefs.isAutoSaveScansEnabled();
      _scans = await _db.getAllScans();
      _isInitialized = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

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

  Future<void> toggleBookmark(String id) async {
    final record = _scans.firstWhere((s) => s.id == id);
    await updateScanDetails(id: id, isBookmarked: !record.isBookmarked);
  }

  Future<void> toggleResolved(String id) async {
    final record = _scans.firstWhere((s) => s.id == id);
    await updateScanDetails(id: id, isResolved: !record.isResolved);
  }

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

  Future<void> clearHistory() async {
    await _db.clearAllScans();
    await _images.clearAllImages();
    _scans = [];
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    await _prefs.setThemeMode(mode);
    notifyListeners();
  }

  Future<void> setAutoSaveScans(bool enabled) async {
    if (_autoSaveScans == enabled) return;
    _autoSaveScans = enabled;
    await _prefs.setAutoSaveScansEnabled(enabled);
    notifyListeners();
  }

  Future<void> setOnboardingCompleted(bool completed) async {
    _onboardingCompleted = completed;
    await _prefs.setOnboardingCompleted(completed);
    notifyListeners();
  }
}
