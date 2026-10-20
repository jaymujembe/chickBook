import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/batch_analytics.dart';
import '../../../data/models/batch_summary.dart';
import '../../../data/models/feed_record.dart';
import '../../../shared/widgets/metric_card.dart';
import '../../../shared/widgets/pill_chip.dart';
import '../../batches/providers/batch_provider.dart';
import '../providers/analytics_provider.dart';
import '../widgets/weekly_bars.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  int? _selectedId; // null means "all batches"

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final analytics = context.watch<AnalyticsProvider>();
    final loading = context.watch<BatchProvider>().loading || analytics.loading;
    final all = analytics.batches;

    final selectedId =
        all.any((a) => a.summary.batch.id == _selectedId) ? _selectedId : null;
    final selected = selectedId == null
        ? all
        : all.where((a) => a.summary.batch.id == selectedId).toList();

    final totals = FlockTotals.of([for (final a in selected) a.summary]);

    // How many weeks to show: up to the oldest batch's age, or the last
    // week that has any records.
    var weeks = 1;
    for (final a in selected) {
      final fromAge = a.summary.batch.ageInDays ~/ 7 + 1;
      final fromData = a.lastActiveWeek + 1;
      weeks = math.max(weeks, math.max(fromAge, fromData));
    }
    weeks = math.min(weeks, BatchAnalytics.maxWeeks);

    final deaths = List<int>.filled(weeks, 0);
    final feedKg = List<double>.filled(weeks, 0);
    final causes = <String, int>{};
    for (final a in selected) {
      for (var w = 0; w < weeks; w++) {
        deaths[w] += a.weeklyDeaths[w];
        feedKg[w] += a.weeklyFeedKg[w];
      }
      a.causes.forEach((k, v) => causes[k] = (causes[k] ?? 0) + v);
    }

    final placed = totals.placed;
    double pct(int d) => placed == 0 ? 0.0 : d / placed * 100;
    final weekLabels = [for (var w = 0; w < weeks; w++) 'W${w + 1}'];
    final bags = [for (final k in feedKg) k / FeedRecord.bagKg];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 48),
                child: Column(
                  spacing: 16,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppColors.greenTint,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.bar_chart_rounded,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Analytics', style: text.headlineMedium),
                            Text(
                              'How your flock is performing',
                              style: text.bodySmall,
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (all.isEmpty)
                      const _EmptyAnalytics()
                    else ...[
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          spacing: 8,
                          children: [
                            PillChip(
                              label: 'All batches ${all.length}',
                              selected: selectedId == null,
                              onTap: () => setState(() => _selectedId = null),
                            ),
                            for (final a in all)
                              PillChip(
                                label: a.summary.batch.name,
                                selected: selectedId == a.summary.batch.id,
                                onTap: () => setState(
                                  () => _selectedId = a.summary.batch.id,
                                ),
                              ),
                          ],
                        ),
                      ),
                      _Kpis(totals: totals),
                      _ChartCard(
                        title: 'Mortality by week',
                        subtitle: 'Birds lost each week, as a % of birds placed',
                        headline:
                            '${totals.mortalityPercent.toStringAsFixed(1)}%',
                        headlineCaption:
                            '${formatNumber(totals.mortality)} birds',
                        child: WeeklyBars(
                          labels: weekLabels,
                          values: [for (final d in deaths) pct(d)],
                          valueLabels: [
                            for (final d in deaths)
                              d == 0 ? '0' : '${pct(d).toStringAsFixed(1)}%',
                          ],
                          color: AppColors.mortality,
                        ),
                      ),
                      _ChartCard(
                        title: 'Why birds were lost',
                        subtitle:
                            'From the cause you type when you record mortality',
                        child: _Causes(causes: causes),
                      ),
                      _ChartCard(
                        title: 'Feed per week',
                        subtitle: 'Bags of feed given each week',
                        headline: '${formatBags(totals.feedBags)} bags',
                        headlineCaption: '${formatNumber(totals.feedKg)} kg',
                        child: WeeklyBars(
                          labels: weekLabels,
                          values: bags,
                          valueLabels: [
                            for (final b in bags) b == 0 ? '0' : formatBags(b),
                          ],
                          color: AppColors.feed,
                        ),
                      ),
                      _ChartCard(
                        title: 'Batch comparison',
                        subtitle: 'How each batch compares. Swipe sideways.',
                        child: _ComparisonTable(batches: all),
                      ),
                    ],
                  ],
                ),
              ),
      ),
    );
  }
}

class _Kpis extends StatelessWidget {
  const _Kpis({required this.totals});

  final FlockTotals totals;

  @override
  Widget build(BuildContext context) {
    final placed = totals.placed;
    final profitPerBird = placed == 0 ? 0.0 : totals.profit / placed;
    final inProfit = profitPerBird >= 0;

    return Column(
      spacing: 12,
      children: [
        IntrinsicHeight(
          child: Row(
            spacing: 12,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: MetricCard(
                  icon: Icons.favorite_border,
                  color: AppColors.primary,
                  tint: AppColors.greenTint,
                  label: 'Livability',
                  value: '${totals.livabilityPercent.toStringAsFixed(1)}%',
                  caption:
                      '${formatNumber(totals.mortality)} of ${formatNumber(placed)} birds lost',
                ),
              ),
              Expanded(
                child: MetricCard(
                  icon: Icons.grain,
                  color: AppColors.feed,
                  tint: AppColors.feedTint,
                  label: 'Feed per bird',
                  value: placed == 0
                      ? '-'
                      : '${(totals.feedKg / placed).toStringAsFixed(2)} kg',
                  caption: 'per bird placed',
                ),
              ),
            ],
          ),
        ),
        IntrinsicHeight(
          child: Row(
            spacing: 12,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: MetricCard(
                  icon: Icons.payments_outlined,
                  color: AppColors.money,
                  tint: AppColors.moneyTint,
                  label: 'Cost per bird',
                  value: placed == 0
                      ? '-'
                      : formatMoney(totals.totalCost / placed),
                  caption: 'chicks + all costs',
                ),
              ),
              Expanded(
                child: MetricCard(
                  icon: inProfit ? Icons.trending_up : Icons.trending_down,
                  color: inProfit ? AppColors.primary : AppColors.redText,
                  tint: inProfit ? AppColors.greenTint : AppColors.redTint,
                  label: 'Profit per bird',
                  value: placed == 0
                      ? '-'
                      : '${inProfit ? '+' : '-'}'
                          '${formatMoney(profitPerBird.abs())}',
                  valueColor: inProfit ? AppColors.primary : AppColors.redText,
                  caption: 'income minus costs',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A white card with a title, an optional big number on the right,
/// and the chart or table inside.
class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.title,
    required this.subtitle,
    required this.child,
    this.headline,
    this.headlineCaption,
  });

  final String title;
  final String subtitle;
  final String? headline;
  final String? headlineCaption;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: AppColors.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: text.titleMedium),
                    const SizedBox(height: 2),
                    Text(subtitle, style: text.bodySmall),
                  ],
                ),
              ),
              if (headline != null) ...[
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(headline!, style: text.headlineSmall),
                    if (headlineCaption != null)
                      Text(headlineCaption!, style: text.bodySmall),
                  ],
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _Causes extends StatelessWidget {
  const _Causes({required this.causes});

  final Map<String, int> causes;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final entries = causes.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    if (entries.isEmpty) {
      return Text('No mortality recorded yet.', style: text.bodySmall);
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final e in entries.take(8))
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.chipBackground,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text.rich(
              TextSpan(
                style: text.bodySmall,
                children: [
                  TextSpan(text: '${e.key}: '),
                  TextSpan(
                    text: '${e.value}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Cell {
  const _Cell(this.text, {this.color, this.bold = false});

  final String text;
  final Color? color;
  final bool bold;
}

/// One column per batch. The metric names stay put while the batches scroll.
class _ComparisonTable extends StatelessWidget {
  const _ComparisonTable({required this.batches});

  final List<BatchAnalytics> batches;

  static const _labelWidth = 118.0;
  static const _colWidth = 104.0;
  static const _headerHeight = 62.0;
  static const _rowHeight = 46.0;

  static const _labels = [
    'Placed',
    'Mortality',
    'Feed per bird',
    'Total costs',
    'Income',
    'Profit',
  ];

  List<_Cell> _cells(BatchSummary s) {
    final placed = s.batch.initialCount;
    final inProfit = s.profit >= 0;
    return [
      _Cell(formatNumber(placed)),
      _Cell('${s.mortalityPercent.toStringAsFixed(1)}%'),
      _Cell(
        placed == 0 ? '-' : '${(s.feedKg / placed).toStringAsFixed(2)} kg',
      ),
      _Cell(formatMoney(s.totalCost)),
      _Cell(formatMoney(s.revenue)),
      _Cell(
        '${inProfit ? '+' : '-'}${formatMoney(s.profit.abs())}',
        color: inProfit ? AppColors.primary : AppColors.redText,
        bold: true,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: _labelWidth,
          child: Column(
            children: [
              const SizedBox(height: _headerHeight),
              for (var i = 0; i < _labels.length; i++)
                Container(
                  height: _rowHeight,
                  width: double.infinity,
                  padding: const EdgeInsets.only(left: 10),
                  alignment: Alignment.centerLeft,
                  color: i.isEven ? AppColors.canvas : null,
                  child: Text(_labels[i], style: text.bodySmall),
                ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final b in batches)
                  SizedBox(
                    width: _colWidth,
                    child: Column(
                      children: [
                        SizedBox(
                          height: _headerHeight,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                b.summary.batch.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.titleMedium?.copyWith(fontSize: 13),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                b.summary.batch.isActive ? 'Active' : 'Done',
                                style: text.labelSmall?.copyWith(
                                  color: b.summary.batch.isActive
                                      ? AppColors.primary
                                      : AppColors.mutedText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        for (final entry in _cells(b.summary).indexed)
                          Container(
                            height: _rowHeight,
                            width: double.infinity,
                            alignment: Alignment.center,
                            color: entry.$1.isEven ? AppColors.canvas : null,
                            child: Text(
                              entry.$2.text,
                              style: text.bodyMedium?.copyWith(
                                color: entry.$2.color,
                                fontWeight: entry.$2.bold
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _EmptyAnalytics extends StatelessWidget {
  const _EmptyAnalytics();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: AppColors.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: AppColors.greenTint,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.bar_chart_rounded,
              size: 36,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 16),
          Text('Nothing to chart yet', style: text.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Add a batch and record some mortality and feed. Your charts '
            'will appear here.',
            style: text.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}