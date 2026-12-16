import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tomatic/main.dart';
import 'package:tomatic/models/prediction_result.dart';
import 'package:tomatic/models/scan_record.dart';
import 'package:tomatic/repositories/scan_repository.dart';
import 'package:tomatic/screens/navigation.dart';
import 'package:tomatic/screens/results_screen.dart';
import 'package:tomatic/services/image_storage_service.dart';
import 'package:tomatic/services/local_database_service.dart';
import 'package:tomatic/services/preferences_service.dart';
import 'package:tomatic/widgets/status_badge.dart';

// Minimal valid 1x1 transparent PNG bytes for Image.file widget tests.
const List<int> _kSamplePngBytes = [
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0A,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
];

/// Exercises navigation tabs and saved-scan result rendering.
void main() {
  sqfliteFfiInit();
  GoogleFonts.config.allowRuntimeFetching = false;

  testWidgets(
      'Material 3 navigation tabs and local scan history render and update',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'onboarding_completed': true});

    late Directory tempDir;
    late LocalDatabaseService dbService;
    late ScanRepository repository;
    late ScanRecord saved;

    await tester.runAsync(() async {
      tempDir = await Directory.systemTemp.createTemp('tomatic_widget_test_');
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
      await repository.setThemeMode(ThemeMode.light);

      final sourceImage = File('${tempDir.path}/leaf.png');
      await sourceImage.writeAsBytes(_kSamplePngBytes);

      saved = await repository.saveScan(
        imageFile: sourceImage,
        predictions: const [
          PredictionResult(label: 'Early blight', confidence: 0.89),
          PredictionResult(label: 'Target Spot', confidence: 0.07),
        ],
        plantName: 'Greenhouse Bed 1',
        notes: 'Lower leaves affected',
      );
    });

    await tester.pumpWidget(
      TomaticApp(
        repository: repository,
        home: MainScreen(repository: repository),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    await tester.runAsync(() async {
      await repository.setThemeMode(ThemeMode.dark);
    });
    await tester.pump(const Duration(milliseconds: 200));
    expect(repository.themeMode, ThemeMode.dark);
    expect(find.byTooltip('Switch to light mode'), findsNothing);

    // Home dashboard shows stats & recent scan
    expect(find.text('Field Summary'), findsOneWidget);
    expect(find.text('Early Blight'), findsOneWidget);
    expect(find.text('Greenhouse Bed 1'), findsOneWidget);

    // Navigate to History tab
    await tester.tap(find.text('History'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Scan History'), findsOneWidget);
    expect(find.text('Early Blight'), findsOneWidget);
    final selectedHistoryFilter =
        tester.widget<FilterChip>(find.widgetWithText(FilterChip, 'All'));
    expect(
      (selectedHistoryFilter.label as Text).style?.color,
      Theme.of(tester.element(find.text('Scan History')))
          .colorScheme
          .onPrimaryContainer,
    );
    await tester.runAsync(() async {
      await repository.setThemeMode(ThemeMode.light);
    });
    await tester.pump(const Duration(milliseconds: 200));
    final selectedHistoryFilterInLightMode =
        tester.widget<FilterChip>(find.widgetWithText(FilterChip, 'All'));
    expect(
      (selectedHistoryFilterInLightMode.label as Text).style?.color,
      Theme.of(tester.element(find.text('Scan History')))
          .colorScheme
          .onPrimaryContainer,
    );
    await tester.runAsync(() async {
      await repository.setThemeMode(ThemeMode.dark);
    });
    await tester.pump(const Duration(milliseconds: 200));

    // Filter to Healthy should hide Early Blight
    await tester.tap(find.widgetWithText(FilterChip, 'Healthy'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('No matching scans'), findsOneWidget);

    // Reset filter to All
    await tester.tap(find.widgetWithText(FilterChip, 'All'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Early Blight'), findsOneWidget);

    // Open Guide tab and verify catalog items + category filter
    await tester.tap(find.text('Guide'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Disease Guide'), findsOneWidget);
    expect(find.text('Bacterial Spot'), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsNothing);
    final bacterialSpotCard = find
        .ancestor(
          of: find.text('Bacterial Spot'),
          matching: find.byType(Card),
        )
        .first;
    expect(
      find.descendant(of: bacterialSpotCard, matching: find.byType(Icon)),
      findsNothing,
    );
    final selectedGuideFilter =
        tester.widget<FilterChip>(find.widgetWithText(FilterChip, 'All'));
    expect(
      (selectedGuideFilter.label as Text).style?.color,
      Theme.of(tester.element(find.text('Disease Guide')))
          .colorScheme
          .onPrimaryContainer,
    );
    await tester.scrollUntilVisible(
      find.text('Powdery Mildew'),
      250,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Powdery Mildew'), findsOneWidget);

    // Open Settings tab and toggle Dark theme mode
    await tester.tap(find.text('Settings'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Settings & About'), findsOneWidget);
    expect(
      find.byTooltip('Switch to light mode'),
      findsOneWidget,
    );

    await tester.runAsync(() async {
      await repository.setThemeMode(ThemeMode.dark);
    });
    await tester.pump(const Duration(milliseconds: 200));
    expect(repository.themeMode, equals(ThemeMode.dark));

    final languageDropdown = find.byType(DropdownButton<String>);
    await tester.ensureVisible(languageDropdown);
    await tester.tap(languageDropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chichewa').last);
    await tester.pumpAndSettle();
    expect(repository.languageCode, 'ny');
    expect(find.text('Makonda & Za App'), findsOneWidget);

    // Verify ResultsScreen renders saved record details
    await tester.pumpWidget(
      TomaticApp(
        repository: repository,
        home: ResultsScreen.fromRecord(
          record: saved,
          repository: repository,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Diagnosis'), findsOneWidget);
    expect(find.text('Early Blight'), findsNWidgets(2));
    expect(find.text('Target Spot'), findsOneWidget);
    expect(find.text('89%'), findsOneWidget);
    expect(find.text('MODEL CONFIDENCE BREAKDOWN'), findsOneWidget);
    final resultScheme =
        Theme.of(tester.element(find.text('Diagnosis'))).colorScheme;
    final dateChip = tester.widget<Chip>(find.byType(Chip).first);
    expect(dateChip.backgroundColor, resultScheme.primaryContainer);
    expect(
      (dateChip.label as Text).style?.color,
      resultScheme.onPrimaryContainer,
    );
    final resolvedChip = tester.widget<FilterChip>(find.byType(FilterChip));
    final resolvedColor = resolvedChip.selected
        ? resultScheme.onPrimaryContainer
        : resultScheme.onSurfaceVariant;
    expect(
      (resolvedChip.label as Text).style?.color,
      resolvedColor,
    );
    final severityBadge = find.byType(StatusBadge).last;
    final resolvedChipFinder = find.byType(FilterChip);
    expect(
      tester.getSize(resolvedChipFinder).height,
      tester.getSize(severityBadge).height,
    );
    expect(
      tester.getTopLeft(resolvedChipFinder).dx,
      greaterThan(tester.getTopRight(severityBadge).dx),
    );

    await tester.runAsync(() async {
      await dbService.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });
  });
}
