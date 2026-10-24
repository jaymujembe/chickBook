import 'package:flutter/foundation.dart';
import '../../../data/models/batch.dart';
import '../../../data/models/batch_summary.dart';
import '../../../data/models/expense.dart';
import '../../../data/models/feed_record.dart';
import '../../../data/models/mortality_record.dart';
import '../../../data/models/sale.dart';
import '../../../data/models/weight_record.dart';
import '../../../data/repositories/batch_repository.dart';
import '../../../data/repositories/expense_repository.dart';
import '../../../data/repositories/feed_repository.dart';
import '../../../data/repositories/mortality_repository.dart';
import '../../../data/repositories/sale_repository.dart';
import '../../../data/repositories/weight_repository.dart';

enum BatchFilter { all, active, completed }

class BatchProvider extends ChangeNotifier {
  BatchProvider({
    BatchRepository? batchRepository,
    MortalityRepository? mortalityRepository,
    FeedRepository? feedRepository,
    ExpenseRepository? expenseRepository,
    SaleRepository? saleRepository,
    WeightRepository? weightRepository,
  })  : _batchRepo = batchRepository ?? BatchRepository(),
        _mortalityRepo = mortalityRepository ?? MortalityRepository(),
        _feedRepo = feedRepository ?? FeedRepository(),
        _expenseRepo = expenseRepository ?? ExpenseRepository(),
        _saleRepo = saleRepository ?? SaleRepository(),
        _weightRepo = weightRepository ?? WeightRepository() {
    load();
  }

  final BatchRepository _batchRepo;
  final MortalityRepository _mortalityRepo;
  final FeedRepository _feedRepo;
  final ExpenseRepository _expenseRepo;
  final SaleRepository _saleRepo;
  final WeightRepository _weightRepo;

  List<BatchSummary> _summaries = [];
  bool _loading = true;
  BatchFilter _filter = BatchFilter.active;

  List<BatchSummary> get all => _summaries;
  bool get loading => _loading;
  BatchFilter get filter => _filter;

  /// Batches that are still running (used by the record forms).
  List<Batch> get activeBatches =>
      _summaries.where((s) => s.batch.isActive).map((s) => s.batch).toList();

  int get activeCount => _summaries.where((s) => s.batch.isActive).length;
  int get completedCount => _summaries.length - activeCount;

  List<BatchSummary> get visible {
    switch (_filter) {
      case BatchFilter.all:
        return _summaries;
      case BatchFilter.active:
        return _summaries.where((s) => s.batch.isActive).toList();
      case BatchFilter.completed:
        return _summaries.where((s) => !s.batch.isActive).toList();
    }
  }

  Future<void> load() async {
    _summaries = await _batchRepo.getSummaries();
    _loading = false;
    notifyListeners();
  }

  void setFilter(BatchFilter filter) {
    _filter = filter;
    notifyListeners();
  }

  /// Saves the batch and returns its new id.
  Future<int> addBatch(Batch batch) async {
    final id = await _batchRepo.add(batch);
    await load();
    return id;
  }

  Future<void> recordMortality(MortalityRecord record) async {
    await _mortalityRepo.add(record);
    await load();
  }

  Future<void> recordFeed(FeedRecord record) async {
    await _feedRepo.add(record);
    await load();
  }

  Future<void> recordExpense(Expense expense) async {
    await _expenseRepo.add(expense);
    await load();
  }

  Future<void> recordSale(Sale sale) async {
    await _saleRepo.add(sale);
    await load();
  }

  Future<void> recordWeight(WeightRecord record) async {
    await _weightRepo.add(record);
    await load();
  }

  /// Marks a batch as finished, with today as its end date.
  Future<void> closeBatch(Batch batch) async {
    await _batchRepo.update(
      batch.copyWith(status: 'closed', endDate: DateTime.now()),
    );
    await load();
  }

  Future<void> reopenBatch(Batch batch) async {
    await _batchRepo.update(
      batch.copyWith(status: 'active', clearEndDate: true),
    );
    await load();
  }

  /// Deletes the batch and all its records.
  Future<void> deleteBatch(int id) async {
    await _batchRepo.delete(id);
    await load();
  }
}