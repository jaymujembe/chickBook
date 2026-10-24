import 'package:flutter/foundation.dart';
import '../../../data/models/batch_analytics.dart';
import '../../../data/models/batch_summary.dart';
import '../../../data/repositories/analytics_repository.dart';

/// Keeps the Analytics numbers up to date. It is told whenever the batch
/// list changes, so new records show up here without any extra work.
class AnalyticsProvider extends ChangeNotifier {
  AnalyticsProvider({AnalyticsRepository? repository})
      : _repo = repository ?? AnalyticsRepository();

  final AnalyticsRepository _repo;

  List<BatchSummary> _summaries = [];
  List<BatchAnalytics> _batches = [];
  bool _loading = true;
  bool _disposed = false;

  List<BatchAnalytics> get batches => _batches;
  bool get loading => _loading;

  /// Called every time the batch list may have changed.
  void onBatchesChanged(List<BatchSummary> summaries) {
    if (identical(summaries, _summaries)) return;
    _summaries = summaries;
    _reload(summaries);
  }

  Future<void> _reload(List<BatchSummary> summaries) async {
    final mortality = await _repo.allMortality();
    final feed = await _repo.allFeed();
    final weights = await _repo.allWeights();
    final sales = await _repo.allSales();
    // Stop if the screen is gone, or a newer update has already started.
    if (_disposed || !identical(summaries, _summaries)) return;

    _batches = [
      for (final s in summaries)
        BatchAnalytics.build(s, mortality, feed, weights, sales),
    ];
    _loading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}