import '../database/app_database.dart';
import '../models/vaccination_record.dart';

class VaccinationRepository {
  VaccinationRepository({AppDatabase? database})
      : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  Future<int> add(VaccinationRecord record) async {
    final db = await _database.database;
    return db.insert('vaccinations', record.toMap());
  }

  /// Saves several records in one go.
  Future<void> addAll(List<VaccinationRecord> records) async {
    final db = await _database.database;
    final b = db.batch();
    for (final r in records) {
      b.insert('vaccinations', r.toMap());
    }
    await b.commit(noResult: true);
  }

  /// Every vaccination, soonest first.
  Future<List<VaccinationRecord>> getAll() async {
    final db = await _database.database;
    final rows = await db.query(
      'vaccinations',
      orderBy: 'scheduled_date ASC, id ASC',
    );
    return rows.map(VaccinationRecord.fromMap).toList();
  }

  Future<int> update(VaccinationRecord record) async {
    final db = await _database.database;
    return db.update(
      'vaccinations',
      record.toMap(),
      where: 'id = ?',
      whereArgs: [record.id],
    );
  }

  Future<int> delete(int id) async {
    final db = await _database.database;
    return db.delete('vaccinations', where: 'id = ?', whereArgs: [id]);
  }
}