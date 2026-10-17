import 'batch.dart';
import 'feed_record.dart';

/// A batch plus the totals we work out from its records.
/// We never store "birds alive". We calculate it, so it is always right.
class BatchSummary {
  final Batch batch;
  final int mortality; // birds that died or were culled
  final int sold; // birds sold so far
  final double feedKg; // feed given so far
  final double expenses; // money spent, not counting the chicks

  const BatchSummary({
    required this.batch,
    this.mortality = 0,
    this.sold = 0,
    this.feedKg = 0,
    this.expenses = 0,
  });

  /// Birds still in the house.
  int get liveBirds => batch.initialCount - mortality - sold;

  /// Mortality as a percent of birds placed, e.g. 1.7
  double get mortalityPercent =>
      batch.initialCount == 0 ? 0.0 : mortality / batch.initialCount * 100;

  double get feedBags => feedKg / FeedRecord.bagKg;

  /// The chicks plus everything else spent on this batch.
  double get totalCost => batch.chickCost + expenses;

  factory BatchSummary.fromMap(Map<String, Object?> map) {
    return BatchSummary(
      batch: Batch.fromMap(map),
      mortality: (map['mortality_total'] as num?)?.toInt() ?? 0,
      sold: (map['sold_total'] as num?)?.toInt() ?? 0,
      feedKg: (map['feed_total'] as num?)?.toDouble() ?? 0.0,
      expenses: (map['expense_total'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

/// Totals across several batches. The Home screen uses this.
class FlockTotals {
  final int placed;
  final int mortality;
  final int liveBirds;
  final double feedKg;
  final double totalCost;

  const FlockTotals({
    required this.placed,
    required this.mortality,
    required this.liveBirds,
    required this.feedKg,
    required this.totalCost,
  });

  factory FlockTotals.of(List<BatchSummary> summaries) {
    var placed = 0;
    var mortality = 0;
    var live = 0;
    var feed = 0.0;
    var cost = 0.0;
    for (final s in summaries) {
      placed += s.batch.initialCount;
      mortality += s.mortality;
      live += s.liveBirds;
      feed += s.feedKg;
      cost += s.totalCost;
    }
    return FlockTotals(
      placed: placed,
      mortality: mortality,
      liveBirds: live,
      feedKg: feed,
      totalCost: cost,
    );
  }

  double get mortalityPercent => placed == 0 ? 0.0 : mortality / placed * 100;

  /// Birds that survived, as a percent of birds placed.
  double get livabilityPercent => placed == 0 ? 0.0 : 100 - mortalityPercent;

  double get feedBags => feedKg / FeedRecord.bagKg;

  /// What each bird in the house has cost so far.
  double get costPerLiveBird => liveBirds <= 0 ? 0.0 : totalCost / liveBirds;
}