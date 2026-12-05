import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../constants/app_constants.dart';

/// Offline-first SQLite database with UUID primary keys and sync metadata.
class LocalDatabase {
  Database? _db;
  final DatabaseFactory? _customFactory;
  final String? _customPath;

  LocalDatabase({DatabaseFactory? databaseFactory, String? dbPath})
      : _customFactory = databaseFactory,
        _customPath = dbPath;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    final factory = _customFactory ?? databaseFactory;
    final path = _customPath ?? p.join(await getDatabasesPath(), AppConstants.localDbName);
    _db = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: AppConstants.localDbVersion,
        onCreate: _onCreate,
      ),
    );
    return _db!;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id TEXT PRIMARY KEY,
        role TEXT NOT NULL,
        full_name TEXT NOT NULL,
        email TEXT,
        phone TEXT,
        preferred_language TEXT NOT NULL DEFAULT 'en',
        pin_hash TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        synced INTEGER NOT NULL DEFAULT 0,
        sync_attempts INTEGER NOT NULL DEFAULT 0,
        last_sync_attempt TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE patients (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        age INTEGER,
        gender TEXT,
        preferred_language TEXT NOT NULL DEFAULT 'en',
        link_code TEXT,
        baseline_profile TEXT NOT NULL DEFAULT 'BEGINNER',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        synced INTEGER NOT NULL DEFAULT 0,
        sync_attempts INTEGER NOT NULL DEFAULT 0,
        last_sync_attempt TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE caretakers (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        organization TEXT,
        worker_role TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        synced INTEGER NOT NULL DEFAULT 0,
        sync_attempts INTEGER NOT NULL DEFAULT 0,
        last_sync_attempt TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE family_members (
        id TEXT PRIMARY KEY,
        patient_id TEXT NOT NULL,
        name TEXT NOT NULL,
        relationship_label TEXT NOT NULL,
        nickname TEXT,
        local_photo_path TEXT,
        voice_note_path TEXT,
        pronunciation_hint TEXT,
        notes TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        synced INTEGER NOT NULL DEFAULT 0,
        sync_attempts INTEGER NOT NULL DEFAULT 0,
        last_sync_attempt TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE medicines (
        id TEXT PRIMARY KEY,
        patient_id TEXT NOT NULL,
        name TEXT NOT NULL,
        dosage_text TEXT NOT NULL,
        schedule_time TEXT NOT NULL,
        frequency TEXT NOT NULL DEFAULT 'daily',
        start_date TEXT,
        end_date TEXT,
        instructions TEXT,
        today_status TEXT NOT NULL DEFAULT 'pending',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        synced INTEGER NOT NULL DEFAULT 0,
        sync_attempts INTEGER NOT NULL DEFAULT 0,
        last_sync_attempt TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE tasks (
        id TEXT PRIMARY KEY,
        patient_id TEXT NOT NULL,
        title TEXT NOT NULL,
        task_date TEXT NOT NULL,
        task_time TEXT NOT NULL,
        repeat_frequency TEXT NOT NULL DEFAULT 'daily',
        description TEXT,
        status TEXT NOT NULL DEFAULT 'pending',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        synced INTEGER NOT NULL DEFAULT 0,
        sync_attempts INTEGER NOT NULL DEFAULT 0,
        last_sync_attempt TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE games (
        id TEXT PRIMARY KEY,
        slug TEXT UNIQUE NOT NULL,
        name TEXT NOT NULL,
        category TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE game_sessions (
        id TEXT PRIMARY KEY,
        patient_id TEXT NOT NULL,
        game_slug TEXT NOT NULL,
        difficulty TEXT NOT NULL,
        duration_seconds INTEGER NOT NULL,
        attempts INTEGER NOT NULL,
        accuracy REAL NOT NULL,
        score REAL NOT NULL,
        max_score REAL NOT NULL DEFAULT 100.0,
        completion_status TEXT NOT NULL DEFAULT 'completed',
        language_code TEXT NOT NULL DEFAULT 'en',
        started_at TEXT NOT NULL,
        completed_at TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        synced INTEGER NOT NULL DEFAULT 0,
        sync_attempts INTEGER NOT NULL DEFAULT 0,
        last_sync_attempt TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE game_scores (
        id TEXT PRIMARY KEY,
        session_id TEXT NOT NULL,
        patient_id TEXT NOT NULL,
        game_slug TEXT NOT NULL,
        score REAL NOT NULL,
        accuracy REAL NOT NULL,
        recorded_at TEXT NOT NULL,
        synced INTEGER NOT NULL DEFAULT 0,
        sync_attempts INTEGER NOT NULL DEFAULT 0,
        last_sync_attempt TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE baseline_profiles (
        name TEXT PRIMARY KEY,
        grid_rows INTEGER NOT NULL,
        grid_cols INTEGER NOT NULL,
        item_count INTEGER NOT NULL,
        time_limit_sec INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE dda_configurations (
        game_slug TEXT PRIMARY KEY,
        patient_id TEXT NOT NULL,
        current_difficulty TEXT NOT NULL,
        grid_rows INTEGER NOT NULL,
        grid_cols INTEGER NOT NULL,
        item_count INTEGER NOT NULL,
        time_limit_sec INTEGER NOT NULL,
        choices_count INTEGER NOT NULL,
        distractors_count INTEGER NOT NULL,
        rounds INTEGER NOT NULL,
        sequence_length INTEGER NOT NULL,
        last_reason TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE notifications (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        body TEXT NOT NULL,
        scheduled_at TEXT,
        status TEXT NOT NULL DEFAULT 'pending',
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE sync_queue (
        id TEXT PRIMARY KEY,
        client_id TEXT NOT NULL,
        record_type TEXT NOT NULL,
        payload_json TEXT NOT NULL,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        synced INTEGER NOT NULL DEFAULT 0,
        sync_attempts INTEGER NOT NULL DEFAULT 0,
        last_sync_attempt TEXT,
        last_error TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE language_preferences (
        patient_id TEXT PRIMARY KEY,
        language_code TEXT NOT NULL DEFAULT 'en',
        voice_enabled INTEGER NOT NULL DEFAULT 1,
        updated_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
