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
  final double revenue; // money received from sales

  const BatchSummary({
    required this.batch,
    this.mortality = 0,
    this.sold = 0,
    this.feedKg = 0,
    this.expenses = 0,
    this.revenue = 0,
  });

  /// Birds still in the house.
  int get liveBirds => batch.initialCount - mortality - sold;

  /// Mortality as a percent of birds placed, e.g. 1.7
  double get mortalityPercent =>
      batch.initialCount == 0 ? 0.0 : mortality / batch.initialCount * 100;

  double get feedBags => feedKg / FeedRecord.bagKg;

  /// The chicks plus everything else spent on this batch.
  double get totalCost => batch.chickCost + expenses;

  /// Money in, minus money out.
  double get profit => revenue - totalCost;

  /// The average price received per bird so far. Null if nothing is sold yet.
  double? get averageSalePrice => sold == 0 ? null : revenue / sold;

  /// Profit if every bird still alive were sold at [pricePerBird].
  double estimatedProfitAt(double pricePerBird) =>
      profit + liveBirds * pricePerBird;

  /// The price per remaining bird at which profit is exactly zero.
  /// Null if no birds are left. Zero if the costs are already covered.
  double? get breakEvenPricePerBird {
    if (liveBirds <= 0) return null;
    final needed = (totalCost - revenue) / liveBirds;
    return needed < 0 ? 0.0 : needed;
  }

  factory BatchSummary.fromMap(Map<String, Object?> map) {
    return BatchSummary(
      batch: Batch.fromMap(map),
      mortality: (map['mortality_total'] as num?)?.toInt() ?? 0,
      sold: (map['sold_total'] as num?)?.toInt() ?? 0,
      feedKg: (map['feed_total'] as num?)?.toDouble() ?? 0.0,
      expenses: (map['expense_total'] as num?)?.toDouble() ?? 0.0,
      revenue: (map['revenue_total'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

/// Totals across several batches. The Home screen uses this.
class FlockTotals {
  final int placed;
  final int mortality;
  final int liveBirds;
  final int sold;
  final double feedKg;
  final double totalCost;
  final double revenue;

  const FlockTotals({
    required this.placed,
    required this.mortality,
    required this.liveBirds,
    required this.sold,
    required this.feedKg,
    required this.totalCost,
    required this.revenue,
  });

  factory FlockTotals.of(List<BatchSummary> summaries) {
    var placed = 0;
    var mortality = 0;
    var live = 0;
    var sold = 0;
    var feed = 0.0;
    var cost = 0.0;
    var revenue = 0.0;
    for (final s in summaries) {
      placed += s.batch.initialCount;
      mortality += s.mortality;
      live += s.liveBirds;
      sold += s.sold;
      feed += s.feedKg;
      cost += s.totalCost;
      revenue += s.revenue;
    }
    return FlockTotals(
      placed: placed,
      mortality: mortality,
      liveBirds: live,
      sold: sold,
      feedKg: feed,
      totalCost: cost,
      revenue: revenue,
    );
  }

  double get mortalityPercent => placed == 0 ? 0.0 : mortality / placed * 100;

  /// Birds that survived, as a percent of birds placed.
  double get livabilityPercent => placed == 0 ? 0.0 : 100 - mortalityPercent;

  double get feedBags => feedKg / FeedRecord.bagKg;

  /// What each bird in the house has cost so far.
  double get costPerLiveBird => liveBirds <= 0 ? 0.0 : totalCost / liveBirds;

  /// Money in, minus money out.
  double get profit => revenue - totalCost;

  /// The average price received per bird so far. Null if nothing is sold yet.
  double? get averageSalePrice => sold == 0 ? null : revenue / sold;

  /// Profit if every bird still alive were sold at [pricePerBird].
  double estimatedProfitAt(double pricePerBird) =>
      profit + liveBirds * pricePerBird;

  /// The price per remaining bird at which profit is exactly zero.
  /// Null if no birds are left. Zero if the costs are already covered.
  double? get breakEvenPricePerBird {
    if (liveBirds <= 0) return null;
    final needed = (totalCost - revenue) / liveBirds;
    return needed < 0 ? 0.0 : needed;
  }
}