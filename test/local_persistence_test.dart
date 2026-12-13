import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tomatic/models/prediction_result.dart';
import 'package:tomatic/models/scan_record.dart';
import 'package:tomatic/repositories/scan_repository.dart';
import 'package:tomatic/services/image_storage_service.dart';
import 'package:tomatic/services/local_database_service.dart';
import 'package:tomatic/services/preferences_service.dart';

/// Exercises SQLite records, preferences, and scan repository persistence.
void main() {
  sqfliteFfiInit();

  group('LocalDatabaseService', () {
    late LocalDatabaseService dbService;

    setUp(() {
      dbService = LocalDatabaseService(
        dbPath: inMemoryDatabasePath,
        databaseFactory: databaseFactoryFfi,
      );
    });

    tearDown(() async {
      await dbService.close();
    });

    test('inserts, queries, searches, updates, and deletes scan records',
        () async {
      final now = DateTime(2026, 11, 27, 10, 30);
      final record1 = ScanRecord(
        id: 'scan-1',
        imagePath: '/tmp/leaf1.jpg',
        topLabel: 'Early blight',
        topConfidence: 0.92,
        predictions: const [
          PredictionResult(label: 'Early blight', confidence: 0.92),
          PredictionResult(label: 'Target Spot', confidence: 0.05),
        ],
        plantName: 'Greenhouse Row 1',
        notes: 'Lower leaf spotting',
        modelVersion: 'MobileNetV2-12c-v1',
        createdAt: now,
        updatedAt: now,
      );

      final record2 = ScanRecord(
        id: 'scan-2',
        imagePath: '/tmp/leaf2.jpg',
        topLabel: 'healthy',
        topConfidence: 0.97,
        predictions: const [
          PredictionResult(label: 'healthy', confidence: 0.97),
        ],
        plantName: 'Bed B',
        modelVersion: 'MobileNetV2-12c-v1',
        createdAt: now.add(const Duration(minutes: 5)),
        updatedAt: now.add(const Duration(minutes: 5)),
      );

      await dbService.insertScan(record1);
      await dbService.insertScan(record2);

      final all = await dbService.getAllScans();
      expect(all.length, equals(2));
      expect(all.first.id, equals('scan-2')); // ordered DESC by created_at

      final searchMatches =
          await dbService.getAllScans(searchQuery: 'Greenhouse');
      expect(searchMatches.length, equals(1));
      expect(searchMatches.first.id, equals('scan-1'));

      final updated = record1.copyWith(
        isBookmarked: true,
        isResolved: true,
        notes: 'Applied copper spray',
      );
      await dbService.updateScan(updated);

      final fetched = await dbService.getScanById('scan-1');
      expect(fetched, isNotNull);
      expect(fetched!.isBookmarked, isTrue);
      expect(fetched.isResolved, isTrue);
      expect(fetched.notes, equals('Applied copper spray'));

      final bookmarked = await dbService.getAllScans(onlyBookmarked: true);
      expect(bookmarked.length, equals(1));

      await dbService.deleteScan('scan-1');
      expect((await dbService.getAllScans()).length, equals(1));

      await dbService.clearAllScans();
      expect(await dbService.getAllScans(), isEmpty);
    });
  });

  group('PreferencesService', () {
    test('persists onboarding, themeMode, language, and autoSaveScans',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = PreferencesService();

      expect(await prefs.isOnboardingCompleted(), isFalse);
      expect(await prefs.getThemeMode(), equals(ThemeMode.system));
      expect(await prefs.isAutoSaveScansEnabled(), isTrue);
      expect(await prefs.getLanguageCode(), 'en');

      await prefs.setOnboardingCompleted(true);
      await prefs.setThemeMode(ThemeMode.dark);
      await prefs.setAutoSaveScansEnabled(false);
      await prefs.setLanguageCode('ny');

      expect(await prefs.isOnboardingCompleted(), isTrue);
      expect(await prefs.getThemeMode(), equals(ThemeMode.dark));
      expect(await prefs.isAutoSaveScansEnabled(), isFalse);
      expect(await prefs.getLanguageCode(), 'ny');
    });
  });

  group('ScanRepository end-to-end', () {
    late Directory tempDir;
    late LocalDatabaseService dbService;
    late ScanRepository repository;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      tempDir = await Directory.systemTemp.createTemp('tomatic_repo_test_');
      dbService = LocalDatabaseService(
        dbPath: inMemoryDatabasePath,
        databaseFactory: databaseFactoryFfi,
      );
      repository = ScanRepository(
        databaseService: dbService,
        imageStorageService: ImageStorageService(rootDirectory: tempDir),
        preferencesService: PreferencesService(),
      );
      await repository.initialize();
    });

    tearDown(() async {
      await dbService.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test(
        'saves scan with durable image copy, updates stats, and deletes cleanly',
        () async {
      final sourceImage = File('${tempDir.path}/temp_capture.jpg');
      await sourceImage.writeAsBytes([1, 2, 3, 4]);

      final saved = await repository.saveScan(
        imageFile: sourceImage,
        predictions: const [
          PredictionResult(label: 'Late blight', confidence: 0.88),
          PredictionResult(label: 'Early blight', confidence: 0.08),
        ],
        plantName: 'Plot North',
      );

      expect(repository.scans.length, equals(1));
      expect(File(saved.imagePath).existsSync(), isTrue);
      expect(saved.imagePath, isNot(equals(sourceImage.path)));
      expect(repository.stats.totalScans, equals(1));
      expect(repository.stats.activeIssueCount, equals(1));
      expect(repository.stats.mostCommonDiseaseLabel, equals('Late blight'));

      await repository.toggleResolved(saved.id);
      expect(repository.stats.activeIssueCount, equals(0));

      await repository.deleteScan(saved.id);
      expect(repository.scans, isEmpty);
      expect(File(saved.imagePath).existsSync(), isFalse);
      // Original file outside scan_images/ remains untouched
      expect(sourceImage.existsSync(), isTrue);
    });
  });
}
