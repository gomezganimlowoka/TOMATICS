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

  LocalDatabaseService({
    String? dbPath,
    DatabaseFactory? databaseFactory,
  })  : _customPath = dbPath,
        _customFactory = databaseFactory;

  static final LocalDatabaseService instance = LocalDatabaseService();

  static bool _ffiInitialized = false;

  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }
    _database = await _open();
    return _database!;
  }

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

  Future<String> _defaultDbPath() async {
    if (Platform.isLinux || Platform.isWindows) {
      final dir = await getApplicationSupportDirectory();
      return p.join(dir.path, AppConstants.databaseName);
    }
    final dbDir = await sqflite.getDatabasesPath();
    return p.join(dbDir, AppConstants.databaseName);
  }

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

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createUsersTable(db);
    }
  }

  Future<void> _createUsersTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableUsers (
        id TEXT PRIMARY KEY,
        full_name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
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
  }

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
        'email': account.email,
        'farm_name': account.farmName,
        'password_salt': passwordSalt,
        'password_hash': passwordHash,
        'created_at': account.createdAt.millisecondsSinceEpoch,
        'updated_at': account.updatedAt.millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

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

  Future<void> insertScan(ScanRecord record) async {
    final db = await database;
    await db.insert(
      tableScanRecords,
      record.toDbMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateScan(ScanRecord record) async {
    final db = await database;
    await db.update(
      tableScanRecords,
      record.toDbMap(),
      where: 'id = ?',
      whereArgs: [record.id],
    );
  }

  Future<void> deleteScan(String id) async {
    final db = await database;
    await db.delete(
      tableScanRecords,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> clearAllScans() async {
    final db = await database;
    await db.delete(tableScanRecords);
  }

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

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
