import '../database/app_database.dart';
import '../models/weight_record.dart';

class WeightRepository {
  WeightRepository({AppDatabase? database})
      : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  Future<int> add(WeightRecord record) async {
    final db = await _database.database;
    return db.insert('weight_records', record.toMap());
  }

  Future<List<WeightRecord>> getForBatch(int batchId) async {
    final db = await _database.database;
    final rows = await db.query(
      'weight_records',
      where: 'batch_id = ?',
      whereArgs: [batchId],
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(WeightRecord.fromMap).toList();
  }

  Future<int> delete(int id) async {
    final db = await _database.database;
    return db.delete('weight_records', where: 'id = ?', whereArgs: [id]);
  }
}