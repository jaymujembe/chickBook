import 'package:flutter/foundation.dart';
import '../../../data/models/expense.dart';
import '../../../data/models/feed_record.dart';
import '../../../data/models/mortality_record.dart';
import '../../../data/models/sale.dart';
import '../../../data/models/weight_record.dart';
import '../../../data/repositories/expense_repository.dart';
import '../../../data/repositories/feed_repository.dart';
import '../../../data/repositories/mortality_repository.dart';
import '../../../data/repositories/sale_repository.dart';
import '../../../data/repositories/weight_repository.dart';

/// Holds the record lists for ONE batch while its details screen is open.
class BatchDetailProvider extends ChangeNotifier {
  BatchDetailProvider({
    required this.batchId,
    required this.onChanged,
    MortalityRepository? mortalityRepository,
    FeedRepository? feedRepository,
    ExpenseRepository? expenseRepository,
    SaleRepository? saleRepository,
    WeightRepository? weightRepository,
  })  : _mortalityRepo = mortalityRepository ?? MortalityRepository(),
        _feedRepo = feedRepository ?? FeedRepository(),
        _expenseRepo = expenseRepository ?? ExpenseRepository(),
        _saleRepo = saleRepository ?? SaleRepository(),
        _weightRepo = weightRepository ?? WeightRepository() {
    load();
  }

  final int batchId;

  /// Called after a record is deleted, so the batch totals refresh everywhere.
  final VoidCallback onChanged;

  final MortalityRepository _mortalityRepo;
  final FeedRepository _feedRepo;
  final ExpenseRepository _expenseRepo;
  final SaleRepository _saleRepo;
  final WeightRepository _weightRepo;

  List<MortalityRecord> _mortality = [];
  List<FeedRecord> _feed = [];
  List<Expense> _expenses = [];
  List<Sale> _sales = [];
  List<WeightRecord> _weights = [];
  bool _loading = true;
  bool _disposed = false;

  List<MortalityRecord> get mortality => _mortality;
  List<FeedRecord> get feed => _feed;
  List<Expense> get expenses => _expenses;
  List<Sale> get sales => _sales;
  List<WeightRecord> get weights => _weights;
  bool get loading => _loading;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> load() async {
    final mortality = await _mortalityRepo.getForBatch(batchId);
    final feed = await _feedRepo.getForBatch(batchId);
    final expenses = await _expenseRepo.getForBatch(batchId);
    final sales = await _saleRepo.getForBatch(batchId);
    final weights = await _weightRepo.getForBatch(batchId);
    if (_disposed) return; // the screen was closed while we were loading
    _mortality = mortality;
    _feed = feed;
    _expenses = expenses;
    _sales = sales;
    _weights = weights;
    _loading = false;
    notifyListeners();
  }

  Future<void> deleteMortality(MortalityRecord record) =>
      _delete(() => _mortalityRepo.delete(record.id!));

  Future<void> deleteFeed(FeedRecord record) =>
      _delete(() => _feedRepo.delete(record.id!));

  Future<void> deleteExpense(Expense expense) =>
      _delete(() => _expenseRepo.delete(expense.id!));

  Future<void> deleteSale(Sale sale) =>
      _delete(() => _saleRepo.delete(sale.id!));

  Future<void> deleteWeight(WeightRecord record) =>
      _delete(() => _weightRepo.delete(record.id!));

  Future<void> _delete(Future<void> Function() action) async {
    await action();
    await load();
    onChanged();
  }
}