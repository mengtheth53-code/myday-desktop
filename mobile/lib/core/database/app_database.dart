import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Singleton SQLite Database Engine for 100% Offline-First Personal Desktop & Mobile use.
///
/// Stores the SQLite database file (`my_personal_app.db`) safely inside the user's
/// Application Documents directory (`path_provider`) so Windows UAC/Program Files
/// permissions never block writes.
class AppDatabase {
  static final AppDatabase instance = AppDatabase._internal();
  AppDatabase._internal();

  static const String dbFileName = 'my_personal_app.db';
  static const int _dbVersion = 2;

  Database? _db;
  Future<Database>? _openingFuture;
  String? _dbPath;
  bool _ffiInitialized = false;
  bool _useInMemoryForTests = false;
  String? _testCustomPath;

  /// Broadcasts changes when restore/reset happens so open screens can refresh.
  final ValueNotifier<int> dataVersion = ValueNotifier<int>(0);

  /// Enables an isolated SQLite database (in-memory or custom temp path) for automated tests.
  @visibleForTesting
  void configureForTesting({String? customPath}) {
    _useInMemoryForTests = customPath == null;
    _testCustomPath = customPath;
    _dbPath = customPath;
    _initFfiIfDesktop();
  }

  void _initFfiIfDesktop() {
    if (_ffiInitialized || kIsWeb) return;
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
    _ffiInitialized = true;
  }

  /// Resolves a guaranteed-writable, OS-safe database file path.
  ///
  /// Uses `AppData` (`getApplicationSupportDirectory`) on Windows/macOS/Linux so
  /// OneDrive file locks and Windows Controlled Folder Access on `Documents`
  /// never trigger SQLite error 14 (`SQLITE_CANTOPEN`), and uses `Documents`
  /// on Android/iOS.
  Future<String> getDatabasePath() async {
    if (_testCustomPath != null) {
      return _testCustomPath!;
    }
    if (_useInMemoryForTests) {
      return inMemoryDatabasePath;
    }
    if (_dbPath != null) return _dbPath!;

    final bool isDesktop = !kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS);
    final List<Future<Directory> Function()> candidates = isDesktop
        ? [getApplicationSupportDirectory, getApplicationDocumentsDirectory]
        : [getApplicationDocumentsDirectory, getApplicationSupportDirectory];

    for (final getDir in candidates) {
      try {
        final dir = await getDir();
        if (!await dir.exists()) {
          await dir.create(recursive: true);
        }
        final probe = File(p.join(dir.path, '.db_write_probe'));
        await probe.writeAsString('ok');
        await probe.delete();
        _dbPath = p.join(dir.path, dbFileName);
        return _dbPath!;
      } catch (e) {
        debugPrint('[AppDatabase] Directory probe failed ($e), trying fallback...');
      }
    }

    final fallbackDir = Directory.systemTemp;
    _dbPath = p.join(fallbackDir.path, dbFileName);
    return _dbPath!;
  }

  /// Returns an open SQLite [Database] instance, creating tables on first run.
  Future<Database> get database async {
    if (_db != null && _db!.isOpen) {
      return _db!;
    }
    if (_openingFuture != null) {
      return _openingFuture!;
    }

    _openingFuture = _openInternal();
    try {
      _db = await _openingFuture!;
      return _db!;
    } finally {
      _openingFuture = null;
    }
  }

  Future<Database> _openInternal() async {
    _initFfiIfDesktop();
    final path = await getDatabasePath();
    debugPrint('[AppDatabase] Opening SQLite database at: $path');
    try {
      final db = await openDatabase(
        path,
        version: _dbVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      );
      debugPrint('[AppDatabase] SQLite ready: $path');
      return db;
    } catch (e, st) {
      debugPrint('[AppDatabase] ERROR opening SQLite: $e\n$st');
      rethrow;
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    // 1. Tasks Table
    await db.execute('''
      CREATE TABLE tasks (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        description TEXT,
        status TEXT NOT NULL DEFAULT 'TODO',
        priority TEXT NOT NULL DEFAULT 'MEDIUM',
        due_date TEXT,
        due_time TEXT,
        category TEXT,
        goal_id INTEGER,
        goal_title TEXT,
        estimated_minutes INTEGER,
        completed_at TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    // 2. Habits Table
    await db.execute('''
      CREATE TABLE habits (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        description TEXT,
        category TEXT,
        frequency TEXT NOT NULL DEFAULT 'DAILY',
        target TEXT,
        active INTEGER NOT NULL DEFAULT 1,
        current_streak INTEGER NOT NULL DEFAULT 0,
        longest_streak INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    // 3. Habit Completions Table (for local streak calculation)
    await db.execute('''
      CREATE TABLE habit_completions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        habit_id INTEGER NOT NULL,
        completed_date TEXT NOT NULL,
        created_at TEXT NOT NULL,
        UNIQUE(habit_id, completed_date),
        FOREIGN KEY (habit_id) REFERENCES habits (id) ON DELETE CASCADE
      )
    ''');

    // 4. Goals Table
    await db.execute('''
      CREATE TABLE goals (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        description TEXT,
        category TEXT,
        start_date TEXT,
        target_date TEXT,
        status TEXT NOT NULL DEFAULT 'NOT_STARTED',
        target_metric TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    // 5. My Job — ABA Bank Small Business Loan Officer Leads & Pipeline Table
    await db.execute('''
      CREATE TABLE job_leads (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        -- Section 1: Core Lead & Pipeline Data
        lead_code TEXT NOT NULL,
        client_name TEXT NOT NULL,
        phone_number TEXT NOT NULL,
        client_type TEXT NOT NULL DEFAULT 'New Lead',
        business_name TEXT NOT NULL,
        business_type TEXT NOT NULL DEFAULT 'Retail/Shop',
        location_area TEXT,
        requested_amount REAL NOT NULL DEFAULT 0,
        requested_currency TEXT NOT NULL DEFAULT 'USD',
        loan_purpose TEXT NOT NULL DEFAULT 'Working Capital',
        pipeline_stage TEXT NOT NULL DEFAULT 'New Lead',
        next_follow_up_date TEXT,
        quick_note TEXT,
        -- Section 2: Financial, CBC & Credit Data
        business_years TEXT,
        legal_doc_status TEXT NOT NULL DEFAULT 'Patent/License Available',
        monthly_revenue REAL NOT NULL DEFAULT 0,
        monthly_operating_expense REAL NOT NULL DEFAULT 0,
        existing_debt_monthly REAL NOT NULL DEFAULT 0,
        net_cash_flow REAL NOT NULL DEFAULT 0,
        cbc_status TEXT NOT NULL DEFAULT 'Not Checked',
        proposed_tenor_months INTEGER NOT NULL DEFAULT 24,
        estimated_installment REAL NOT NULL DEFAULT 0,
        -- Section 3: Collateral, Site Visit & Post-Disbursement
        collateral_type TEXT NOT NULL DEFAULT 'Hard Title',
        collateral_owner TEXT,
        collateral_location TEXT,
        estimated_collateral_value REAL NOT NULL DEFAULT 0,
        site_visit_date TEXT,
        site_visit_findings TEXT,
        land_office_status TEXT NOT NULL DEFAULT 'Not Started',
        disbursement_date TEXT,
        repayment_health TEXT NOT NULL DEFAULT 'On Time',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    // 6. Local App Preferences / Profile
    await db.execute('''
      CREATE TABLE app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    // 7. Social Hub (YouTube / Facebook / TikTok)
    await _createSocialTables(db);
  }

  /// Schema migrations for existing installs (data is always preserved).
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createSocialTables(db);
    }
  }

  /// Social Hub tables. `IF NOT EXISTS` makes this safe for create, upgrade and restore.
  Future<void> _createSocialTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS social_channels (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        platform TEXT NOT NULL,
        name TEXT NOT NULL,
        handle TEXT,
        url TEXT,
        followers INTEGER NOT NULL DEFAULT 0,
        total_views INTEGER NOT NULL DEFAULT 0,
        posts_count INTEGER NOT NULL DEFAULT 0,
        engagement_rate REAL NOT NULL DEFAULT 0,
        notes TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS social_channel_stats (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        channel_id INTEGER NOT NULL,
        stat_date TEXT NOT NULL,
        followers INTEGER NOT NULL DEFAULT 0,
        total_views INTEGER NOT NULL DEFAULT 0,
        UNIQUE(channel_id, stat_date),
        FOREIGN KEY (channel_id) REFERENCES social_channels (id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS social_posts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        platform TEXT NOT NULL,
        title TEXT NOT NULL,
        caption TEXT,
        hashtags TEXT,
        video_url TEXT,
        stage TEXT NOT NULL DEFAULT 'Idea',
        publish_date TEXT,
        views INTEGER NOT NULL DEFAULT 0,
        likes INTEGER NOT NULL DEFAULT 0,
        comments INTEGER NOT NULL DEFAULT 0,
        shares INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
  }

  /// Returns basic record counts and file size for the Settings Backup card.
  Future<Map<String, dynamic>> getDatabaseStats() async {
    final db = await database;
    final path = await getDatabasePath();

    int fileBytes = 0;
    if (!_useInMemoryForTests) {
      final file = File(path);
      if (await file.exists()) {
        fileBytes = await file.length();
      }
    }

    Future<int> countTable(String table) async {
      final res = await db.rawQuery('SELECT COUNT(*) AS cnt FROM $table');
      return Sqflite.firstIntValue(res) ?? 0;
    }

    return {
      'path': path,
      'sizeBytes': fileBytes,
      'tasks': await countTable('tasks'),
      'habits': await countTable('habits'),
      'goals': await countTable('goals'),
      'jobLeads': await countTable('job_leads'),
      'socialChannels': await countTable('social_channels'),
      'socialPosts': await countTable('social_posts'),
    };
  }

  /// Safely closes the database connection (e.g., before copying/replacing `.db`).
  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
    }
    _db = null;
  }

  /// Safely closes the database, reads all bytes for cross-platform backup, and reopens.
  Future<Uint8List> readDatabaseBytes() async {
    final sourcePath = await getDatabasePath();
    await database;
    await close();
    try {
      return await File(sourcePath).readAsBytes();
    } finally {
      await database;
    }
  }

  /// Copies the current SQLite database file to [destinationPath].
  /// Closes and reopens the handle cleanly so Windows file locks never block the copy.
  Future<File> backupDatabaseTo(String destinationPath) async {
    final sourcePath = await getDatabasePath();
    // Ensure DB exists & flushed before copy
    await database;
    await close();

    try {
      final sourceFile = File(sourcePath);
      final destFile = File(destinationPath);
      if (!await destFile.parent.exists()) {
        await destFile.parent.create(recursive: true);
      }
      return await sourceFile.copy(destinationPath);
    } finally {
      await database;
    }
  }

  /// Validates and restores a SQLite `.db` backup from [backupFilePath].
  Future<void> restoreDatabaseFrom(String backupFilePath) async {
    final backupFile = File(backupFilePath);
    if (!await backupFile.exists()) {
      throw Exception('Backup file does not exist.');
    }

    // Validate SQLite magic header ("SQLite format 3\0")
    final bytes = await backupFile.openRead(0, 16).first;
    const sqliteHeader = 'SQLite format 3';
    final headerText = String.fromCharCodes(bytes.take(15));
    if (bytes.length < 16 || headerText != sqliteHeader) {
      throw Exception('Selected file is not a valid SQLite (.db) database.');
    }

    final targetPath = await getDatabasePath();
    await close();

    // Keep a safety backup in case the selected file fails schema checks
    final targetFile = File(targetPath);
    final safetyPath = '$targetPath.bak';
    if (await targetFile.exists()) {
      await targetFile.copy(safetyPath);
    }

    try {
      await backupFile.copy(targetPath);
      // Verify schema can be opened and has job_leads/tasks tables
      final reopened = await database;
      await _ensureMissingTables(reopened);
      dataVersion.value++;
    } catch (e) {
      // Rollback from safety backup if restore fails
      final safetyFile = File(safetyPath);
      if (await safetyFile.exists()) {
        await close();
        await safetyFile.copy(targetPath);
        await database;
      }
      rethrow;
    }
  }

  /// Ensures older backups still receive any missing tables smoothly.
  Future<void> _ensureMissingTables(Database db) async {
    final existing = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table'",
    );
    final names = existing.map((r) => r['name'] as String).toSet();
    if (!names.contains('tasks') ||
        !names.contains('habits') ||
        !names.contains('goals') ||
        !names.contains('job_leads')) {
      await _onCreate(db, _dbVersion);
    }
    // Backups made before Social Hub existed (idempotent).
    await _createSocialTables(db);
  }

  void notifyDataChanged() {
    dataVersion.value++;
  }
}
