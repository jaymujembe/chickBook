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

  // From the latest weigh-in (null if the batch has never been weighed)
  final double? latestWeightKg; // average weight of one bird
  final DateTime? weightDate;
  final double feedAtWeightKg; // feed given up to the weigh-in day
  final int deadAtWeight; // birds lost up to the weigh-in day
  final int soldAtWeight; // birds sold up to the weigh-in day

  const BatchSummary({
    required this.batch,
    this.mortality = 0,
    this.sold = 0,
    this.feedKg = 0,
    this.expenses = 0,
    this.revenue = 0,
    this.latestWeightKg,
    this.weightDate,
    this.feedAtWeightKg = 0,
    this.deadAtWeight = 0,
    this.soldAtWeight = 0,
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

  // ---- weights ----

  /// Birds alive on the day of the latest weigh-in.
  int get aliveAtWeight => batch.initialCount - deadAtWeight - soldAtWeight;

  /// Days from arrival to the latest weigh-in.
  int? get weightAgeDays {
    final date = weightDate;
    if (date == null) return null;
    DateTime day(DateTime x) => DateTime(x.year, x.month, x.day);
    return day(date).difference(day(batch.startDate)).inDays;
  }

  /// Feed conversion ratio at the latest weigh-in: kg of feed given for each
  /// kg of bird. An estimate, based on your feed and mortality records.
  double? get fcr {
    final weight = latestWeightKg;
    if (weight == null || aliveAtWeight <= 0) return null;
    final flockKg = aliveAtWeight * weight;
    if (flockKg <= 0 || feedAtWeightKg <= 0) return null;
    return feedAtWeightKg / flockKg;
  }

  /// Average daily gain per bird in grams, from arrival to the latest weigh-in.
  double? get dailyGainGrams {
    final weight = latestWeightKg;
    final days = weightAgeDays;
    if (weight == null || days == null || days <= 0) return null;
    return weight * 1000 / days;
  }

  factory BatchSummary.fromMap(Map<String, Object?> map) {
    final weightDate = map['weight_date'] as String?;
    return BatchSummary(
      batch: Batch.fromMap(map),
      mortality: (map['mortality_total'] as num?)?.toInt() ?? 0,
      sold: (map['sold_total'] as num?)?.toInt() ?? 0,
      feedKg: (map['feed_total'] as num?)?.toDouble() ?? 0.0,
      expenses: (map['expense_total'] as num?)?.toDouble() ?? 0.0,
      revenue: (map['revenue_total'] as num?)?.toDouble() ?? 0.0,
      latestWeightKg: (map['weight_avg'] as num?)?.toDouble(),
      weightDate: weightDate == null ? null : DateTime.parse(weightDate),
      feedAtWeightKg: (map['feed_at_weight'] as num?)?.toDouble() ?? 0.0,
      deadAtWeight: (map['dead_at_weight'] as num?)?.toInt() ?? 0,
      soldAtWeight: (map['sold_at_weight'] as num?)?.toInt() ?? 0,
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