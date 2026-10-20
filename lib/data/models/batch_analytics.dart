import 'batch_summary.dart';
import 'feed_record.dart';
import 'mortality_record.dart';

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

String _capitalize(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// One batch's numbers for the Analytics tab: its totals, plus how mortality
/// and feed were spread over the weeks of its life.
class BatchAnalytics {
  /// The most weeks we track (week 1 = the first 7 days after arrival).
  static const int maxWeeks = 12;

  final BatchSummary summary;
  final List<int> weeklyDeaths; // birds lost in each week
  final List<double> weeklyFeedKg; // feed given in each week
  final Map<String, int> causes; // why birds were lost

  const BatchAnalytics({
    required this.summary,
    required this.weeklyDeaths,
    required this.weeklyFeedKg,
    required this.causes,
  });

  /// The last week (counting from 0) that has any mortality or feed.
  int get lastActiveWeek {
    for (var w = maxWeeks - 1; w >= 0; w--) {
      if (weeklyDeaths[w] > 0 || weeklyFeedKg[w] > 0) return w;
    }
    return 0;
  }

  factory BatchAnalytics.build(
    BatchSummary summary,
    List<MortalityRecord> mortality,
    List<FeedRecord> feed,
  ) {
    final start = _dateOnly(summary.batch.startDate);

    int weekOf(DateTime date) {
      final days = _dateOnly(date).difference(start).inDays;
      if (days < 0) return 0;
      final week = days ~/ 7;
      return week >= maxWeeks ? maxWeeks - 1 : week;
    }

    final deaths = List<int>.filled(maxWeeks, 0);
    final feedKg = List<double>.filled(maxWeeks, 0);
    final causes = <String, int>{};

    for (final r in mortality) {
      if (r.batchId != summary.batch.id) continue;
      deaths[weekOf(r.date)] += r.count;

      final cause = r.cause?.trim().toLowerCase();
      final label = (cause == null || cause.isEmpty)
          ? (r.kind == MortalityRecord.cull ? 'Culled' : 'Not stated')
          : _capitalize(cause);
      causes[label] = (causes[label] ?? 0) + r.count;
    }

    for (final f in feed) {
      if (f.batchId != summary.batch.id) continue;
      feedKg[weekOf(f.date)] += f.quantityKg;
    }

    return BatchAnalytics(
      summary: summary,
      weeklyDeaths: deaths,
      weeklyFeedKg: feedKg,
      causes: causes,
    );
  }
}