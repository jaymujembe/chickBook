import '../database/app_database.dart';
import '../models/mortality_record.dart';

class MortalityRepository {
  MortalityRepository({AppDatabase? database})
      : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  Future<int> add(MortalityRecord record) async {
    final db = await _database.database;
    return db.insert('mortality_records', record.toMap());
  }

  Future<List<MortalityRecord>> getForBatch(int batchId) async {
    final db = await _database.database;
    final rows = await db.query(
      'mortality_records',
      where: 'batch_id = ?',
      whereArgs: [batchId],
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(MortalityRecord.fromMap).toList();
  }

  Future<int> delete(int id) async {
    final db = await _database.database;
    return db.delete('mortality_records', where: 'id = ?', whereArgs: [id]);
  }
}