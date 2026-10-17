import '../database/app_database.dart';
import '../models/expense.dart';

class ExpenseRepository {
  ExpenseRepository({AppDatabase? database})
      : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  Future<int> add(Expense expense) async {
    final db = await _database.database;
    return db.insert('expenses', expense.toMap());
  }

  Future<List<Expense>> getForBatch(int batchId) async {
    final db = await _database.database;
    final rows = await db.query(
      'expenses',
      where: 'batch_id = ?',
      whereArgs: [batchId],
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(Expense.fromMap).toList();
  }

  Future<int> delete(int id) async {
    final db = await _database.database;
    return db.delete('expenses', where: 'id = ?', whereArgs: [id]);
  }
}