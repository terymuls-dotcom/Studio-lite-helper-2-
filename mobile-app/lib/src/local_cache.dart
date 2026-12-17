import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class LocalCache {
  Database? _database;

  Future<void> open() async {
    final directory = await getDatabasesPath();
    _database = await openDatabase(
      p.join(directory, 'studio_lite_mobile.sqlite3'),
      version: 1,
      onCreate: (database, version) async {
        await database.execute('''
          CREATE TABLE cache_entries (
            cache_key TEXT PRIMARY KEY NOT NULL,
            value_json TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');
      },
    );
  }

  Future<void> write(String key, Map<String, dynamic> value) async {
    final database = _database;
    if (database == null) throw StateError('Local cache has not been opened.');
    await database.insert(
      'cache_entries',
      {
        'cache_key': key,
        'value_json': jsonEncode(value),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, dynamic>?> read(String key) async {
    final database = _database;
    if (database == null) return null;
    final rows = await database.query(
      'cache_entries',
      columns: ['value_json'],
      where: 'cache_key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return jsonDecode(rows.first['value_json']! as String) as Map<String, dynamic>;
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
