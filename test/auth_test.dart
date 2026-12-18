import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:tomatic/repositories/auth_repository.dart';
import 'package:tomatic/repositories/scan_repository.dart';
import 'package:tomatic/screens/about_screen.dart';
import 'package:tomatic/screens/landing_screen.dart';
import 'package:tomatic/screens/login_screen.dart';
import 'package:tomatic/screens/navigation.dart';
import 'package:tomatic/screens/register_screen.dart';
import 'package:tomatic/services/image_storage_service.dart';
import 'package:tomatic/services/local_database_service.dart';
import 'package:tomatic/services/preferences_service.dart';

/// Exercises local account persistence and authentication UI flows.
void main() {
  sqfliteFfiInit();

  group('AuthRepository', () {
    late LocalDatabaseService dbService;
    late AuthRepository authRepo;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      dbService = LocalDatabaseService(
        dbPath: inMemoryDatabasePath,
        databaseFactory: databaseFactoryFfi,
      );
      authRepo = AuthRepository(
        databaseService: dbService,
        preferencesService: PreferencesService(),
      );
      await authRepo.initialize();
    });

    tearDown(() async {
      await dbService.close();
    });

    test('registers user, prevents duplicates, logs out, and logs back in',
        () async {
      expect(authRepo.isSignedIn, isFalse);

      final user = await authRepo.register(
        fullName: 'Chimwemwe Banda',
        username: 'chimwemwe',
        email: 'Chim@Farm.MW ',
        password: 'password123',
        farmName: 'Lilongwe Plot A',
      );

      expect(user.fullName, equals('Chimwemwe Banda'));
      expect(user.username, equals('chimwemwe'));
      expect(user.email, equals('chim@farm.mw'));
      expect(user.farmName, equals('Lilongwe Plot A'));
      expect(authRepo.isSignedIn, isTrue);
      expect(authRepo.currentUser?.id, equals(user.id));

      // Duplicate email registration must fail
      await expectLater(
        () => authRepo.register(
          fullName: 'Another Grower',
          username: 'chimwemwe',
          email: 'chim@farm.mw',
          password: 'otherpassword',
        ),
        throwsA(isA<AuthException>()),
      );

      // Logout clears active session
      await authRepo.logout();
      expect(authRepo.isSignedIn, isFalse);
      expect(authRepo.currentUser, isNull);

      // Wrong password must fail
      await expectLater(
        () => authRepo.login(
          email: 'chim@farm.mw',
          password: 'wrongpassword',
        ),
        throwsA(isA<AuthException>()),
      );

      // Valid credentials restore session
      final loggedIn = await authRepo.login(
        username: 'CHIMWEMWE',
        password: 'password123',
      );
      expect(loggedIn.id, equals(user.id));
      expect(authRepo.isSignedIn, isTrue);

      // Session survives across new AuthRepository initialization
      final restoredRepo = AuthRepository(
        databaseService: dbService,
        preferencesService: PreferencesService(),
      );
      await restoredRepo.initialize();
      expect(restoredRepo.isSignedIn, isTrue);
      expect(restoredRepo.currentUser?.email, equals('chim@farm.mw'));
    });

    test('upgrades v1 database schema to v2 with users table intact', () async {
      final tempDir =
          await Directory.systemTemp.createTemp('tomatic_v1_upgrade_');
      final dbPath = '${tempDir.path}/legacy.db';
      try {
        // Create legacy v1 database with only scan_records
        final legacyDb = await databaseFactoryFfi.openDatabase(
          dbPath,
          options: OpenDatabaseOptions(
            version: 1,
            onCreate: (db, _) async {
              await db.execute('''
                CREATE TABLE scan_records (
                  id TEXT PRIMARY KEY,
                  image_path TEXT NOT NULL,
                  top_label TEXT NOT NULL,
                  top_confidence REAL NOT NULL,
                  predictions_json TEXT NOT NULL,
                  plant_name TEXT,
                  notes TEXT,
                  is_bookmarked INTEGER NOT NULL DEFAULT 0,
                  is_resolved INTEGER NOT NULL DEFAULT 0,
                  model_version TEXT NOT NULL,
                  created_at INTEGER NOT NULL,
                  updated_at INTEGER NOT NULL
                )
              ''');
            },
          ),
        );
        await legacyDb.close();

        final upgradedDbService = LocalDatabaseService(
          dbPath: dbPath,
          databaseFactory: databaseFactoryFfi,
        );
        final upgradedAuth = AuthRepository(
          databaseService: upgradedDbService,
          preferencesService: PreferencesService(),
        );
        await upgradedAuth.initialize();

        final created = await upgradedAuth.register(
          fullName: 'Upgraded Grower',
          email: 'upgrade@farm.mw',
          password: 'secret123',
        );
        expect(created.email, equals('upgrade@farm.mw'));
        await upgradedDbService.close();
      } finally {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      }
    });
  });

  group('Auth UI flows', () {
    late Directory tempDir;
    late LocalDatabaseService dbService;
    late ScanRepository scanRepo;
    late AuthRepository authRepo;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      tempDir = await Directory.systemTemp.createTemp('tomatic_auth_ui_');
      dbService = LocalDatabaseService(
        dbPath: inMemoryDatabasePath,
        databaseFactory: databaseFactoryFfi,
      );
      scanRepo = ScanRepository(
        databaseService: dbService,
        imageStorageService: ImageStorageService(rootDirectory: tempDir),
        preferencesService: PreferencesService(),
      );
      authRepo = AuthRepository(
        databaseService: dbService,
        preferencesService: PreferencesService(),
      );
      await scanRepo.initialize();
      await authRepo.initialize();
    });

    tearDown(() async {
      await dbService.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    /// Wraps a screen in the Material theme used by widget tests.
    Widget wrapWithMaterial(Widget home) {
      return MaterialApp(
        theme: ThemeData(useMaterial3: true),
        home: home,
      );
    }

    testWidgets(
        'onboarding shows images on all 3 pages and Get Started routes to LoginScreen',
        (tester) async {
      await tester.pumpWidget(
        wrapWithMaterial(
          LandingScreen(
            repository: scanRepo,
            authRepository: authRepo,
          ),
        ),
      );
      await tester.pump();

      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image is AssetImage &&
              (widget.image as AssetImage).assetName ==
                  'assets/images/Camera.png',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image is AssetImage &&
              (widget.image as AssetImage).assetName == 'assets/images/AI.png',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.image is AssetImage &&
              (widget.image as AssetImage).assetName ==
                  'assets/images/results.png',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Get Started'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('onboarding Skip routes unauthenticated user to LoginScreen',
        (tester) async {
      await tester.pumpWidget(
        wrapWithMaterial(
          LandingScreen(
            repository: scanRepo,
            authRepository: authRepo,
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text('Sign in'), findsOneWidget);
    });

    /// Pumps frames while waiting for asynchronous widget state to settle.
    Future<void> settleRealAsync(
      WidgetTester tester,
      bool Function() condition,
    ) async {
      await tester.pump();
      for (var i = 0; i < 40; i++) {
        if (condition()) break;
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)),
        );
        await tester.pump();
      }
      await tester.pump(const Duration(milliseconds: 450));
    }

    testWidgets(
        'user can register from LoginScreen -> RegisterScreen -> MainScreen',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        wrapWithMaterial(
          LoginScreen(
            repository: scanRepo,
            authRepository: authRepo,
          ),
        ),
      );

      await tester.ensureVisible(find.text('Create Account'));
      await tester.tap(find.text('Create Account'));
      await tester.pumpAndSettle();
      expect(find.byType(RegisterScreen), findsOneWidget);

      final fields = find.byType(TextFormField);
      final values = [
        'Thoko Phiri',
        'thoko_phiri',
        'thoko@farm.mw',
        'Greenhouse 2',
        'secret123',
        'secret123',
      ];
      for (var i = 0; i < values.length; i++) {
        await tester.ensureVisible(fields.at(i));
        await tester.pump();
        await tester.enterText(fields.at(i), values[i]);
      }

      await tester
          .ensureVisible(find.widgetWithText(FilledButton, 'Create Account'));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Create Account'));
      await settleRealAsync(tester, () => authRepo.isSignedIn);

      expect(authRepo.isSignedIn, isTrue);
      expect(authRepo.currentUser?.fullName, equals('Thoko Phiri'));
      expect(authRepo.currentUser?.username, equals('thoko_phiri'));
      expect(authRepo.currentUser?.email, equals('thoko@farm.mw'));
      expect(find.byType(MainScreen), findsOneWidget);
    });

    testWidgets(
        'LoginScreen shows error on invalid password and signs in on valid credentials',
        (tester) async {
      await tester.runAsync(() async {
        await authRepo.register(
          fullName: 'Madalitso Phiri',
          email: 'madalitso@farm.mw',
          password: 'password123',
        );
        await authRepo.logout();
      });

      await tester.pumpWidget(
        wrapWithMaterial(
          LoginScreen(
            repository: scanRepo,
            authRepository: authRepo,
          ),
        ),
      );

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'madalitso@farm.mw');
      await tester.enterText(fields.at(1), 'wrongpass');

      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Sign In'));
      await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 250)),
      );
      await tester.pump();

      expect(authRepo.isSignedIn, isFalse);
      expect(find.text('Invalid username or password.'), findsOneWidget);

      await tester.enterText(fields.at(1), 'password123');
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Sign In'));
      await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));
      await settleRealAsync(tester, () => authRepo.isSignedIn);

      expect(authRepo.isSignedIn, isTrue);
      expect(find.byType(MainScreen), findsOneWidget);
    });

    testWidgets('signed-in user sees profile in AboutScreen and can sign out',
        (tester) async {
      await tester.runAsync(() async {
        await authRepo.register(
          fullName: 'Kondwani Mwanza',
          email: 'kondwani@farm.mw',
          password: 'password123',
          farmName: 'Dedza Ridge',
        );
      });

      await tester.pumpWidget(
        wrapWithMaterial(
          AboutScreen(
            repository: scanRepo,
            authRepository: authRepo,
          ),
        ),
      );

      expect(find.text('Kondwani Mwanza'), findsOneWidget);
      expect(find.text('@kondwani'), findsOneWidget);
      expect(find.text('Dedza Ridge'), findsOneWidget);

      await tester.tap(find.text('Sign Out'));
      await tester.pumpAndSettle();
      expect(find.text('Sign out of Tomatic?'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Sign Out'));
      await tester.pumpAndSettle();

      expect(authRepo.isSignedIn, isFalse);
      expect(find.byType(LoginScreen), findsOneWidget);
    });
  });
}
