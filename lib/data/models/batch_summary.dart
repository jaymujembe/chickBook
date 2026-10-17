import 'batch.dart';
import 'feed_record.dart';

/// A batch plus the totals we work out from its records.
/// We never store "birds alive". We calculate it, so it is always right.
class BatchSummary {
  final Batch batch;
  final int mortality; // birds that died or were culled
  final int sold; // birds sold so far
  final double feedKg; // feed given so far

  const BatchSummary({
    required this.batch,
    this.mortality = 0,
    this.sold = 0,
    this.feedKg = 0,
  });

  /// Birds still in the house.
  int get liveBirds => batch.initialCount - mortality - sold;

  /// Mortality as a percent of birds placed, e.g. 1.7
  double get mortalityPercent =>
      batch.initialCount == 0 ? 0.0 : mortality / batch.initialCount * 100;

  double get feedBags => feedKg / FeedRecord.bagKg;

  factory BatchSummary.fromMap(Map<String, Object?> map) {
    return BatchSummary(
      batch: Batch.fromMap(map),
      mortality: (map['mortality_total'] as num?)?.toInt() ?? 0,
      sold: (map['sold_total'] as num?)?.toInt() ?? 0,
      feedKg: (map['feed_total'] as num?)?.toDouble() ?? 0.0,
    );
  }
}