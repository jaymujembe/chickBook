import 'batch_summary.dart';
import 'feed_record.dart';
import 'mortality_record.dart';
import 'sale.dart';
import 'weekly_target.dart';
import 'weight_record.dart';

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

String _capitalize(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// One batch's numbers for the Analytics tab: why birds were lost, and its
/// average weight and FCR at the end of each week.
class BatchAnalytics {
  final BatchSummary summary;

  /// Why birds were lost, and how many for each reason.
  final Map<String, int> causes;

  /// Average bird weight (kg) from the latest weigh-in of each week 1 to 6.
  /// Null where the batch was not weighed that week.
  final List<double?> weeklyWeightKg;

  /// FCR worked out at each of those weigh-ins.
  final List<double?> weeklyFcr;

  const BatchAnalytics({
    required this.summary,
    required this.causes,
    required this.weeklyWeightKg,
    required this.weeklyFcr,
  });

  factory BatchAnalytics.build(
    BatchSummary summary,
    List<MortalityRecord> mortality,
    List<FeedRecord> feed,
    List<WeightRecord> weights,
    List<Sale> sales,
  ) {
    final id = summary.batch.id;
    final start = _dateOnly(summary.batch.startDate);

    final myDeaths = mortality.where((m) => m.batchId == id).toList();
    final myFeed = feed.where((f) => f.batchId == id).toList();
    final mySales = sales.where((s) => s.batchId == id).toList();

    // Why birds were lost
    final causes = <String, int>{};
    for (final r in myDeaths) {
      final cause = r.cause?.trim().toLowerCase();
      final label = (cause == null || cause.isEmpty)
          ? (r.kind == MortalityRecord.cull ? 'Culled' : 'Not stated')
          : _capitalize(cause);
      causes[label] = (causes[label] ?? 0) + r.count;
    }

    // Weight and FCR for each week
    const weeks = TargetProgram.weeks;
    final weight = List<double?>.filled(weeks, null);
    final fcr = List<double?>.filled(weeks, null);
    final latestAge = List<int>.filled(weeks, -1);

    for (final w in weights) {
      if (w.batchId != id) continue;

      final day = _dateOnly(w.date);
      final age = day.difference(start).inDays;
      if (age <= 0) continue;

      // Days 1-7 are week 1, days 8-14 are week 2, and so on.
      final week = (age + 6) ~/ 7;
      if (week < 1 || week > weeks) continue;
      final i = week - 1;
      if (age < latestAge[i]) continue; // keep the latest weigh-in of the week
      latestAge[i] = age;
      weight[i] = w.averageKg;

      // FCR on that day: feed given so far, divided by the weight of the
      // birds that were still alive.
      bool upTo(DateTime d) => !_dateOnly(d).isAfter(day);
      final feedKg = myFeed
          .where((f) => upTo(f.date))
          .fold<double>(0, (sum, f) => sum + f.quantityKg);
      final dead = myDeaths
          .where((m) => upTo(m.date))
          .fold<int>(0, (sum, m) => sum + m.count);
      final sold = mySales
          .where((s) => upTo(s.date))
          .fold<int>(0, (sum, s) => sum + s.birdsSold);
      final alive = summary.batch.initialCount - dead - sold;
      final flockKg = alive * w.averageKg;
      fcr[i] = (alive > 0 && feedKg > 0 && flockKg > 0) ? feedKg / flockKg : null;
    }

    return BatchAnalytics(
      summary: summary,
      causes: causes,
      weeklyWeightKg: weight,
      weeklyFcr: fcr,
    );
  }
}