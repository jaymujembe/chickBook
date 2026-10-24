import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/batch_analytics.dart';
import '../../../data/models/batch_summary.dart';
import '../../../data/models/weekly_target.dart';
import '../../../shared/widgets/metric_card.dart';
import '../../../shared/widgets/pill_chip.dart';
import '../../batches/providers/batch_provider.dart';
import '../../more/providers/settings_provider.dart';
import '../../more/screens/target_screen.dart';
import '../providers/analytics_provider.dart';
import '../widgets/compare_line_chart.dart';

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
    final settings = context.watch<SettingsProvider>();
    final loading = context.watch<BatchProvider>().loading || analytics.loading;
    final all = analytics.batches;

    final selectedId =
        all.any((a) => a.summary.batch.id == _selectedId) ? _selectedId : null;
    final selected = selectedId == null
        ? all
        : all.where((a) => a.summary.batch.id == selectedId).toList();

    final totals = FlockTotals.of([for (final a in selected) a.summary]);

    // Why birds were lost, added up across the batches shown
    final causes = <String, int>{};
    for (final a in selected) {
      a.causes.forEach((k, v) => causes[k] = (causes[k] ?? 0) + v);
    }

    // Actual weight and FCR for each week: the average of the batches shown
    const weeks = TargetProgram.weeks;
    final actualWeightG = List<double?>.filled(weeks, null);
    final actualFcr = List<double?>.filled(weeks, null);
    for (var i = 0; i < weeks; i++) {
      final ws = [
        for (final a in selected)
          if (a.weeklyWeightKg[i] != null) a.weeklyWeightKg[i]! * 1000,
      ];
      final fs = [
        for (final a in selected)
          if (a.weeklyFcr[i] != null) a.weeklyFcr[i]!,
      ];
      if (ws.isNotEmpty) {
        actualWeightG[i] = ws.reduce((x, y) => x + y) / ws.length;
      }
      if (fs.isNotEmpty) {
        actualFcr[i] = fs.reduce((x, y) => x + y) / fs.length;
      }
    }

    final targetWeightG = [for (final t in settings.targets) t.weightG];
    final targetFcr = [for (final t in settings.targets) t.fcr];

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
                      _CompareCard(
                        title: 'Weight vs target',
                        subtitle: 'Average bird weight at the end of each week',
                        target: targetWeightG,
                        actual: actualWeightG,
                        format: (v) => '${formatNumber(v)} g',
                        diffFormat: (d) =>
                            '${d >= 0 ? '+' : '-'}${formatNumber(d.abs())} g',
                        higherIsBetter: true,
                        zeroBased: true,
                      ),
                      _CompareCard(
                        title: 'FCR vs target',
                        subtitle:
                            'Feed given for each kg of bird. Lower is better.',
                        target: targetFcr,
                        actual: actualFcr,
                        format: (v) => v.toStringAsFixed(2),
                        diffFormat: (d) =>
                            '${d >= 0 ? '+' : '-'}${d.abs().toStringAsFixed(2)}',
                        higherIsBetter: false,
                        zeroBased: false,
                      ),
                      _ChartCard(
                        title: 'Why birds were lost',
                        subtitle:
                            'From the cause you type when you record mortality',
                        child: _Causes(causes: causes),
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

/// Target and actual for one measure (weight or FCR): a chart and a small
/// table, one row for each week.
class _CompareCard extends StatelessWidget {
  const _CompareCard({
    required this.title,
    required this.subtitle,
    required this.target,
    required this.actual,
    required this.format,
    required this.diffFormat,
    required this.higherIsBetter,
    required this.zeroBased,
  });

  final String title;
  final String subtitle;
  final List<double?> target;
  final List<double?> actual;
  final String Function(double) format;
  final String Function(double) diffFormat;
  final bool higherIsBetter;
  final bool zeroBased;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final hasTarget = target.any((v) => v != null);
    final hasActual = actual.any((v) => v != null);

    return _ChartCard(
      title: title,
      subtitle: subtitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!hasTarget)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.only(left: 12),
              decoration: BoxDecoration(
                color: AppColors.amberTint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Add your breed\'s weekly targets to compare against.',
                      style: text.bodySmall,
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const TargetScreen(),
                      ),
                    ),
                    child: const Text('Set targets'),
                  ),
                ],
              ),
            ),
          if (hasTarget || hasActual)
            CompareLineChart(
              target: target,
              actual: actual,
              format: format,
              zeroBased: zeroBased,
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'Record a weigh-in to see your actual line here.',
                style: text.bodySmall,
              ),
            ),
          const SizedBox(height: 12),
          const Row(
            spacing: 16,
            children: [
              _LegendItem(
                label: 'Target',
                color: AppColors.mutedText,
                dashed: true,
              ),
              _LegendItem(
                label: 'Actual',
                color: AppColors.primary,
                dashed: false,
              ),
            ],
          ),
          const SizedBox(height: 12),
          _CompareTable(
            target: target,
            actual: actual,
            format: format,
            diffFormat: diffFormat,
            higherIsBetter: higherIsBetter,
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.label,
    required this.color,
    required this.dashed,
  });

  final String label;
  final Color color;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 24,
          height: 3,
          child: dashed
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (var i = 0; i < 3; i++)
                      Container(width: 6, height: 3, color: color),
                  ],
                )
              : Container(color: color),
        ),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _CompareTable extends StatelessWidget {
  const _CompareTable({
    required this.target,
    required this.actual,
    required this.format,
    required this.diffFormat,
    required this.higherIsBetter,
  });

  final List<double?> target;
  final List<double?> actual;
  final String Function(double) format;
  final String Function(double) diffFormat;
  final bool higherIsBetter;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    Widget cell(
      String value, {
      required int flex,
      Alignment alignment = Alignment.center,
      Color? color,
      bool bold = false,
    }) {
      return Expanded(
        flex: flex,
        child: Align(
          alignment: alignment,
          child: Text(
            value,
            style: text.bodySmall?.copyWith(
              color: color ?? AppColors.ink,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      );
    }

    Widget row(int i) {
      final t = target[i];
      final a = actual[i];
      var diff = '-';
      Color? diffColor;
      if (t != null && a != null) {
        final d = a - t;
        diff = diffFormat(d);
        final good = higherIsBetter ? d >= 0 : d <= 0;
        diffColor = good ? AppColors.primary : AppColors.redText;
      }

      return Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        color: i.isEven ? AppColors.canvas : null,
        child: Row(
          children: [
            cell('Week ${i + 1}', flex: 2, alignment: Alignment.centerLeft),
            cell(t == null ? '-' : format(t), flex: 3),
            cell(a == null ? '-' : format(a), flex: 3, bold: true),
            cell(diff, flex: 3, color: diffColor, bold: true),
          ],
        ),
      );
    }

    return Column(
      children: [
        Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: AppColors.chipBackground,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              cell('Week',
                  flex: 2, alignment: Alignment.centerLeft, bold: true),
              cell('Target', flex: 3, bold: true),
              cell('Actual', flex: 3, bold: true),
              cell('Difference', flex: 3, bold: true),
            ],
          ),
        ),
        for (var i = 0; i < target.length; i++) row(i),
      ],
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
            'Add a batch and record some mortality, feed and weigh-ins. '
            'Your charts will appear here.',
            style: text.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}