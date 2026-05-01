// lib/services/database_service.dart
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/alarm.dart';
import '../models/streak.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  Database? _database;

  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'nooze.db');
    return await openDatabase(path, version: 1, onCreate: _createTables);
  }

  Future<void> _createTables(Database db, int version) async {
    await db.execute('''
      CREATE TABLE alarms (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        label TEXT NOT NULL,
        hour INTEGER NOT NULL,
        minute INTEGER NOT NULL,
        repeat_days TEXT NOT NULL,
        is_enabled INTEGER NOT NULL DEFAULT 1,
        task_type INTEGER NOT NULL DEFAULT 0,
        task_difficulty INTEGER NOT NULL DEFAULT 2
      )
    ''');
    await db.execute('''
      CREATE TABLE streak (
        id INTEGER PRIMARY KEY DEFAULT 1,
        current_streak INTEGER NOT NULL DEFAULT 0,
        longest_streak INTEGER NOT NULL DEFAULT 0,
        total_dismissals INTEGER NOT NULL DEFAULT 0,
        last_dismissed TEXT
      )
    ''');
  }

  // ── Alarm CRUD ─────────────────────────────────────────────────────

  Future<int> insertAlarm(Alarm alarm) async {
    final db = await database;
    final map = alarm.toMap()..remove('id');
    return await db.insert('alarms', map);
  }

  Future<void> updateAlarm(Alarm alarm) async {
    final db = await database;
    await db.update('alarms', alarm.toMap(),
        where: 'id = ?', whereArgs: [alarm.id]);
  }

  Future<void> deleteAlarm(int id) async {
    final db = await database;
    await db.delete('alarms', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Alarm>> getAllAlarms() async {
    final db = await database;
    final maps = await db.query('alarms', orderBy: 'hour ASC, minute ASC');
    return maps.map((m) => Alarm.fromMap(m)).toList();
  }

  // ── Streak ─────────────────────────────────────────────────────────

  Future<StreakData> getStreak() async {
    final db = await database;
    final maps = await db.query('streak', where: 'id = 1');
    if (maps.isEmpty) return const StreakData();
    return StreakData.fromMap(maps.first);
  }

  Future<void> saveStreak(StreakData streak) async {
    final db = await database;
    final map = streak.toMap()..['id'] = 1;
    await db.insert('streak', map,
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<StreakData> incrementStreak() async {
    final current = await getStreak();
    final updated = current.incrementStreak();
    await saveStreak(updated);
    return updated;
  }
}
