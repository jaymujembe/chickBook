import '../database/app_database.dart';
import '../models/feed_record.dart';
import '../models/mortality_record.dart';
import '../models/sale.dart';
import '../models/weight_record.dart';

/// Reads the records of every batch at once, for the Analytics tab.
class AnalyticsRepository {
  AnalyticsRepository({AppDatabase? database})
      : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  Future<List<MortalityRecord>> allMortality() async {
    final db = await _database.database;
    final rows = await db.query('mortality_records', orderBy: 'date ASC');
    return rows.map(MortalityRecord.fromMap).toList();
  }

  Future<List<FeedRecord>> allFeed() async {
    final db = await _database.database;
    final rows = await db.query('feed_records', orderBy: 'date ASC');
    return rows.map(FeedRecord.fromMap).toList();
  }

  Future<List<WeightRecord>> allWeights() async {
    final db = await _database.database;
    final rows = await db.query('weight_records', orderBy: 'date ASC');
    return rows.map(WeightRecord.fromMap).toList();
  }

  Future<List<Sale>> allSales() async {
    final db = await _database.database;
    final rows = await db.query('sales', orderBy: 'date ASC');
    return rows.map(Sale.fromMap).toList();
  }
}