import 'package:sqflite/sqflite.dart';
import '../database/app_database.dart';

/// Small saved values, such as your usual selling price.
class SettingsRepository {
  SettingsRepository({AppDatabase? database})
      : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  Future<String?> get(String name) async {
    final db = await _database.database;
    final rows = await db.query(
      'settings',
      where: 'name = ?',
      whereArgs: [name],
    );
    return rows.isEmpty ? null : rows.first['value'] as String?;
  }

  Future<void> set(String name, String value) async {
    final db = await _database.database;
    await db.insert(
      'settings',
      {'name': name, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> remove(String name) async {
    final db = await _database.database;
    await db.delete('settings', where: 'name = ?', whereArgs: [name]);
  }
}