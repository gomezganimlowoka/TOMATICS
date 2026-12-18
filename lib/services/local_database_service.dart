import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../core/constants/app_constants.dart';
import '../models/scan_record.dart';
import '../models/user_account.dart';

/// Internal DB representation pairing a [UserAccount] with its salted password hash.
class StoredUserAuth {
  final UserAccount account;
  final String passwordSalt;
  final String passwordHash;

  /// Holds account profile data together with the password verification data.
  /// Creates the stored account and its credential verification values.
  const StoredUserAuth({
    required this.account,
    required this.passwordSalt,
    required this.passwordHash,
  });
}

/// Relational SQLite persistence service for locally saved leaf scans and user accounts.
class LocalDatabaseService {
  static const String tableScanRecords = 'scan_records';
  static const String tableUsers = 'users';

  final String? _customPath;
  final DatabaseFactory? _customFactory;

  Database? _database;

  /// Creates a database service with optional path and factory overrides.
  LocalDatabaseService({
    String? dbPath,
    DatabaseFactory? databaseFactory,
  })  : _customPath = dbPath,
        _customFactory = databaseFactory;

  static final LocalDatabaseService instance = LocalDatabaseService();

  static bool _ffiInitialized = false;

  /// Opens the local database once and reuses it while it remains open.
  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    _database = await _open();
    return _database!;
  }

  /// Opens SQLite with the app's configured schema version and migrations.
  Future<Database> _open() async {
    final factory = _resolveFactory();
    final path = _customPath ?? await _defaultDbPath();

    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: AppConstants.databaseVersion,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
  }

  /// Selects the injected, desktop FFI, or platform SQLite factory.
  DatabaseFactory _resolveFactory() {
    final customFactory = _customFactory;
    if (customFactory != null) return customFactory;
    if (Platform.isLinux || Platform.isWindows) {
      if (!_ffiInitialized) {
        sqfliteFfiInit();
        _ffiInitialized = true;
      }
      return databaseFactoryFfi;
    }
    return sqflite.databaseFactory;
  }

  /// Resolves the platform-appropriate path for the app database.
  Future<String> _defaultDbPath() async {
    if (Platform.isLinux || Platform.isWindows) {
      final dir = await getApplicationSupportDirectory();
      return p.join(dir.path, AppConstants.databaseName);
    }
    final dbDir = await sqflite.getDatabasesPath();
    return p.join(dbDir, AppConstants.databaseName);
  }

  /// Creates scan and account tables plus indexes for common queries.
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableScanRecords (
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

    await db.execute('''
      CREATE INDEX idx_scan_records_created_at
      ON $tableScanRecords (created_at DESC)
    ''');

    await db.execute('''
      CREATE INDEX idx_scan_records_top_label
      ON $tableScanRecords (top_label)
    ''');

    await _createUsersTable(db);
  }

  /// Applies schema changes required between stored database versions.
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createUsersTable(db);
    }
    if (oldVersion < 3) {
      final columns = await db.rawQuery('PRAGMA table_info($tableUsers)');
      final hasUsername = columns.any((column) => column['name'] == 'username');
      if (!hasUsername) {
        await db.execute(
          'ALTER TABLE $tableUsers ADD COLUMN username TEXT',
        );
      }
      await db.execute(
        "UPDATE $tableUsers SET username = LOWER(TRIM(email)) "
        "WHERE username IS NULL OR TRIM(username) = ''",
      );
      await db.execute(
        'CREATE UNIQUE INDEX IF NOT EXISTS idx_users_username '
        'ON $tableUsers (username)',
      );
    }
  }

  /// Creates the local account and unique-email index.
  Future<void> _createUsersTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableUsers (
        id TEXT PRIMARY KEY,
        full_name TEXT NOT NULL,
        username TEXT NOT NULL UNIQUE,
        email TEXT UNIQUE,
        farm_name TEXT,
        password_salt TEXT NOT NULL,
        password_hash TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_users_email
      ON $tableUsers (email)
    ''');
    await db.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_users_username
      ON $tableUsers (username)
    ''');
  }

  /// Saves account details and password verification values as one row.
  Future<void> insertUser({
    required UserAccount account,
    required String passwordSalt,
    required String passwordHash,
  }) async {
    final db = await database;
    await db.insert(
      tableUsers,
      {
        'id': account.id,
        'full_name': account.fullName,
        'username': account.username,
        'email': account.email.isEmpty ? null : account.email,
        'farm_name': account.farmName,
        'password_salt': passwordSalt,
        'password_hash': passwordHash,
        'created_at': account.createdAt.millisecondsSinceEpoch,
        'updated_at': account.updatedAt.millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  /// Returns the account profile matching [id], or null when absent.
  Future<UserAccount?> getUserById(String id) async {
    final db = await database;
    final rows = await db.query(
      tableUsers,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return UserAccount.fromDbMap(rows.first);
  }

  /// Retrieves an account and its password verification values by email.
  Future<StoredUserAuth?> getUserAuthByEmail(String normalizedEmail) async {
    final db = await database;
    final rows = await db.query(
      tableUsers,
      where: 'email = ?',
      whereArgs: [normalizedEmail],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    return StoredUserAuth(
      account: UserAccount.fromDbMap(row),
      passwordSalt: row['password_salt'] as String,
      passwordHash: row['password_hash'] as String,
    );
  }

  /// Retrieves an account and password verification values by username.
  Future<StoredUserAuth?> getUserAuthByUsername(
      String normalizedUsername) async {
    final db = await database;
    final rows = await db.query(
      tableUsers,
      where: 'username = ?',
      whereArgs: [normalizedUsername],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final row = rows.first;
    return StoredUserAuth(
      account: UserAccount.fromDbMap(row),
      passwordSalt: row['password_salt'] as String,
      passwordHash: row['password_hash'] as String,
    );
  }

  /// Inserts or replaces a persisted scan record.
  Future<void> insertScan(ScanRecord record) async {
    final db = await database;
    await db.insert(
      tableScanRecords,
      record.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Updates the stored columns for an existing scan.
  Future<void> updateScan(ScanRecord record) async {
    final db = await database;
    await db.update(
      tableScanRecords,
      record.toDbMap(),
      where: 'id = ?',
      whereArgs: [record.id],
    );
  }

  /// Deletes the database row for the scan with [id].
  Future<void> deleteScan(String id) async {
    final db = await database;
    await db.delete(
      tableScanRecords,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Removes all scan rows without dropping the table.
  Future<void> clearAllScans() async {
    final db = await database;
    await db.delete(tableScanRecords);
  }

  /// Returns one decoded scan by [id], or null when it does not exist.
  Future<ScanRecord?> getScanById(String id) async {
    final db = await database;
    final rows = await db.query(
      tableScanRecords,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return ScanRecord.fromDbMap(rows.first);
  }

  /// Lists scans newest first, optionally filtering by bookmark and text.
  Future<List<ScanRecord>> getAllScans({
    bool onlyBookmarked = false,
    String? searchQuery,
  }) async {
    final db = await database;
    final whereParts = <String>[];
    final whereArgs = <Object?>[];

    if (onlyBookmarked) {
      whereParts.add('is_bookmarked = ?');
      whereArgs.add(1);
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final pattern = '%${searchQuery.trim()}%';
      whereParts.add(
        '(top_label LIKE ? OR plant_name LIKE ? OR notes LIKE ?)',
      );
      whereArgs.addAll([pattern, pattern, pattern]);
    }

    final rows = await db.query(
      tableScanRecords,
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'created_at DESC',
    );

    return rows.map(ScanRecord.fromDbMap).toList();
  }

  /// Closes the open database so the next access can open it again.
  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
