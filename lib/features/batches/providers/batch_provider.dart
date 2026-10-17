import 'package:flutter/foundation.dart';
import '../../../data/models/batch.dart';
import '../../../data/repositories/batch_repository.dart';

enum BatchFilter { all, active, completed }

class BatchProvider extends ChangeNotifier {
  BatchProvider({BatchRepository? repository})
      : _repository = repository ?? BatchRepository() {
    load();
  }

  final BatchRepository _repository;

  List<Batch> _batches = [];
  bool _loading = true;
  BatchFilter _filter = BatchFilter.active;

  List<Batch> get all => _batches;
  bool get loading => _loading;
  BatchFilter get filter => _filter;

  int get activeCount => _batches.where((b) => b.isActive).length;
  int get completedCount => _batches.length - activeCount;

  List<Batch> get visible {
    switch (_filter) {
      case BatchFilter.all:
        return _batches;
      case BatchFilter.active:
        return _batches.where((b) => b.isActive).toList();
      case BatchFilter.completed:
        return _batches.where((b) => !b.isActive).toList();
    }
  }

  Future<void> load() async {
    _batches = await _repository.getAll();
    _loading = false;
    notifyListeners();
  }

  void setFilter(BatchFilter filter) {
    _filter = filter;
    notifyListeners();
  }

  Future<void> addBatch(Batch batch) async {
    await _repository.add(batch);
    await load();
  }
}