import '../database/app_database.dart';
import '../models/sale.dart';

class SaleRepository {
  SaleRepository({AppDatabase? database})
      : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  Future<int> add(Sale sale) async {
    final db = await _database.database;
    return db.insert('sales', sale.toMap());
  }

  Future<List<Sale>> getForBatch(int batchId) async {
    final db = await _database.database;
    final rows = await db.query(
      'sales',
      where: 'batch_id = ?',
      whereArgs: [batchId],
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(Sale.fromMap).toList();
  }

  Future<int> delete(int id) async {
    final db = await _database.database;
    return db.delete('sales', where: 'id = ?', whereArgs: [id]);
  }
}