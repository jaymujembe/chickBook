import 'package:flutter/foundation.dart';
import '../../../data/models/feed_record.dart';
import '../../../data/models/mortality_record.dart';
import '../../../data/repositories/feed_repository.dart';
import '../../../data/repositories/mortality_repository.dart';

class BatchDetailProvider extends ChangeNotifier {
  BatchDetailProvider({
    required this.batchId,
    required this.onChanged,
    MortalityRepository? mortalityRepository,
    FeedRepository? feedRepository,
  })  : _mortalityRepo = mortalityRepository ?? MortalityRepository(),
        _feedRepo = feedRepository ?? FeedRepository() {
    load();
  }

  final int batchId;

  /// Called after a record is deleted, so the batch totals refresh everywhere.
  final VoidCallback onChanged;

  final MortalityRepository _mortalityRepo;
  final FeedRepository _feedRepo;

  List<MortalityRecord> _mortality = [];
  List<FeedRecord> _feed = [];
  bool _loading = true;
  bool _disposed = false;

  List<MortalityRecord> get mortality => _mortality;
  List<FeedRecord> get feed => _feed;
  bool get loading => _loading;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> load() async {
    final mortality = await _mortalityRepo.getForBatch(batchId);
    final feed = await _feedRepo.getForBatch(batchId);
    if (_disposed) return; // the screen was closed while we were loading
    _mortality = mortality;
    _feed = feed;
    _loading = false;
    notifyListeners();
  }

  Future<void> deleteMortality(MortalityRecord record) async {
    await _mortalityRepo.delete(record.id!);
    await load();
    onChanged();
  }

  Future<void> deleteFeed(FeedRecord record) async {
    await _feedRepo.delete(record.id!);
    await load();
    onChanged();
  }
}