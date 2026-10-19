import '../models/batch_summary.dart';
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

   /// Every batch together with its totals (mortality, sold, feed, money).
  Future<List<BatchSummary>> getSummaries() async {
    final db = await _database.database;
    final rows = await db.rawQuery('''
      SELECT b.*,
        COALESCE((SELECT SUM(m.count) FROM mortality_records m
                  WHERE m.batch_id = b.id), 0) AS mortality_total,
        COALESCE((SELECT SUM(s.birds_sold) FROM sales s
                  WHERE s.batch_id = b.id), 0) AS sold_total,
        COALESCE((SELECT SUM(s.total_amount) FROM sales s
                  WHERE s.batch_id = b.id), 0) AS revenue_total,
        COALESCE((SELECT SUM(f.quantity_kg) FROM feed_records f
                  WHERE f.batch_id = b.id), 0) AS feed_total,
        COALESCE((SELECT SUM(e.amount) FROM expenses e
                  WHERE e.batch_id = b.id), 0) AS expense_total
      FROM batches b
      ORDER BY b.start_date DESC
    ''');
    return rows.map(BatchSummary.fromMap).toList();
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