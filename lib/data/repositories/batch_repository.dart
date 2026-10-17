import '../database/app_database.dart';
import '../models/batch.dart';

/// The only place that talks to the batches table.
/// Screens ask this class for data and never touch SQL themselves.
class BatchRepository {
  BatchRepository({AppDatabase? database})
      : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  Future<int> add(Batch batch) async {
    final db = await _database.database;
    return db.insert('batches', batch.toMap());
  }

  Future<List<Batch>> getAll() async {
    final db = await _database.database;
    final rows = await db.query('batches', orderBy: 'start_date DESC');
    return rows.map(Batch.fromMap).toList();
  }

  Future<List<Batch>> getActive() async {
    final db = await _database.database;
    final rows = await db.query(
      'batches',
      where: 'status = ?',
      whereArgs: ['active'],
      orderBy: 'start_date DESC',
    );
    return rows.map(Batch.fromMap).toList();
  }

  Future<Batch?> getById(int id) async {
    final db = await _database.database;
    final rows = await db.query('batches', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : Batch.fromMap(rows.first);
  }

  Future<int> update(Batch batch) async {
    final db = await _database.database;
    return db.update(
      'batches',
      batch.toMap(),
      where: 'id = ?',
      whereArgs: [batch.id],
    );
  }

  Future<int> delete(int id) async {
    final db = await _database.database;
    return db.delete('batches', where: 'id = ?', whereArgs: [id]);
  }
}