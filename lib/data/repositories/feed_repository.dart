import '../database/app_database.dart';
import '../models/feed_record.dart';

class FeedRepository {
  FeedRepository({AppDatabase? database})
      : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  Future<int> add(FeedRecord record) async {
    final db = await _database.database;
    return db.insert('feed_records', record.toMap());
  }

  Future<List<FeedRecord>> getForBatch(int batchId) async {
    final db = await _database.database;
    final rows = await db.query(
      'feed_records',
      where: 'batch_id = ?',
      whereArgs: [batchId],
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(FeedRecord.fromMap).toList();
  }

  Future<int> delete(int id) async {
    final db = await _database.database;
    return db.delete('feed_records', where: 'id = ?', whereArgs: [id]);
  }
}