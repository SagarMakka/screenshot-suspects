import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../models/game_models.dart';

class AppDatabase {
  AppDatabase._(this.database);

  static const schemaVersion = 1;

  final Database database;

  static Future<AppDatabase> open({
    DatabaseFactory? factory,
    String? path,
  }) async {
    final dbFactory = factory ?? databaseFactory;
    final dbPath = path ?? await _defaultPath();
    final db = await dbFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onCreate: (db, version) async {
          await _createSchema(db);
          await db.insert('app_meta', {
            'key': 'schema_version',
            'value': version.toString(),
          });
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          await db.insert(
            'app_meta',
            {
              'key': 'schema_version',
              'value': newVersion.toString(),
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        },
      ),
    );
    return AppDatabase._(db);
  }

  static Future<String> _defaultPath() async {
    final directory = await getApplicationDocumentsDirectory();
    return p.join(directory.path, 'screenshot_suspects.sqlite');
  }

  static Future<void> _createSchema(Database db) async {
    await db.execute('''
      CREATE TABLE generated_cases (
        case_id TEXT PRIMARY KEY,
        date_key TEXT NOT NULL UNIQUE,
        daily_number INTEGER NOT NULL,
        content_json TEXT NOT NULL,
        is_seed INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE case_results (
        case_id TEXT NOT NULL,
        date_key TEXT PRIMARY KEY,
        daily_number INTEGER NOT NULL,
        result_json TEXT NOT NULL,
        completed_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE app_meta (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  Future<void> upsertGeneratedCase(GameCase gameCase, {required bool isSeed}) {
    return database.insert(
      'generated_cases',
      {
        'case_id': gameCase.id,
        'date_key': gameCase.dateKey,
        'daily_number': gameCase.dailyNumber,
        'content_json': gameCase.encode(),
        'is_seed': isSeed ? 1 : 0,
        'created_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<GameCase?> caseForDate(String dateKey) async {
    final rows = await database.query(
      'generated_cases',
      where: 'date_key = ?',
      whereArgs: [dateKey],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    final content = rows.first['content_json'] as String;
    return GameCase.fromJson(jsonDecode(content) as Map<String, dynamic>);
  }

  Future<List<GameCase>> generatedCases() async {
    final rows = await database.query(
      'generated_cases',
      orderBy: 'date_key DESC',
    );
    return rows
        .map((row) => GameCase.fromJson(
              jsonDecode(row['content_json'] as String)
                  as Map<String, dynamic>,
            ))
        .toList(growable: false);
  }

  Future<void> saveResult(CaseResult result) {
    return database.insert(
      'case_results',
      {
        'case_id': result.caseId,
        'date_key': result.dateKey,
        'daily_number': result.dailyNumber,
        'result_json': jsonEncode(result.toJson()),
        'completed_at': result.completedAt.toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<CaseResult?> resultForDate(String dateKey) async {
    final rows = await database.query(
      'case_results',
      where: 'date_key = ?',
      whereArgs: [dateKey],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return CaseResult.fromJson(
      jsonDecode(rows.first['result_json'] as String) as Map<String, dynamic>,
    );
  }

  Future<List<CaseResult>> allResults() async {
    final rows = await database.query('case_results', orderBy: 'date_key DESC');
    return rows
        .map((row) => CaseResult.fromJson(
              jsonDecode(row['result_json'] as String)
                  as Map<String, dynamic>,
            ))
        .toList(growable: false);
  }

  Future<void> setMeta(String key, String value) {
    return database.insert(
      'app_meta',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> getMeta(String key) async {
    final rows = await database.query(
      'app_meta',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return rows.first['value'] as String;
  }

  Future<void> clearProgress() async {
    await database.delete('case_results');
    await database.delete('generated_cases');
  }

  Future<void> close() => database.close();
}
