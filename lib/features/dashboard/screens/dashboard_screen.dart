import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/batch.dart';
import '../../../data/models/batch_summary.dart';
import '../../../shared/widgets/metric_card.dart';
import '../../../shared/widgets/pill_chip.dart';
import '../../batches/providers/batch_provider.dart';
import '../../batches/screens/add_batch_screen.dart';
import '../../vaccination/providers/vaccination_provider.dart';
import '../widgets/tasks_card.dart';
import '../../more/providers/settings_provider.dart';
import '../../../data/models/care_schedule.dart';
import '../widgets/today_tasks_card.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int? _selectedId; // null means "all active batches"

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<BatchProvider>();
    final text = Theme.of(context).textTheme;
    final active = provider.all.where((s) => s.batch.isActive).toList();

    // If the chosen batch is no longer active, fall back to "all".
    final selectedId =
        active.any((s) => s.batch.id == _selectedId) ? _selectedId : null;
    final shown = selectedId == null
        ? active
        : active.where((s) => s.batch.id == selectedId).toList();
    final totals = FlockTotals.of(shown);
    final vaccines = context.watch<VaccinationProvider>();
    final batchById = {for (final b in provider.activeBatches) b.id!: b};
    final tasks = vaccines.dueTasks(batchById.keys.toSet());
    final todaySections = CareSchedule.sectionsFor(
      batches: [for (final s in shown) s.batch],
      vaccinations: vaccines.all,
      date: DateTime.now(),
    );
    final settings = context.watch<SettingsProvider>();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: provider.loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 48),
                child: Column(
                  spacing: 16,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          formatDayLabel(DateTime.now()),
                          style: text.labelSmall?.copyWith(
                            color: AppColors.primary,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          settings.userName == null
                              ? '${_greeting()} 👋'
                              : '${_greeting()}, ${settings.userName} 👋',
                          style: text.headlineMedium,
                        ),
                        if (settings.farmName != null)
                          Text(settings.farmName!, style: text.bodySmall), 
                      ],
                    ),
                    if (active.isEmpty)
                      const _EmptyHome()
                    else ...[
                              if (todaySections.isNotEmpty)
                        TodayTasksCard(sections: todaySections),
                              if (tasks.isNotEmpty)
                        TasksCard(tasks: tasks, batchById: batchById),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          spacing: 8,
                          children: [
                            PillChip(
                              label: 'All Active ${active.length}',
                              selected: selectedId == null,
                              onTap: () => setState(() => _selectedId = null),
                            ),
                            for (final s in active)
                              PillChip(
                                label: s.batch.name,
                                selected: selectedId == s.batch.id,
                                onTap: () =>
                                    setState(() => _selectedId = s.batch.id),
                              ),
                          ],
                        ),
                      ),
                      _OverviewCard(totals: totals, batchCount: shown.length),
                      Row(
                        spacing: 12,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: MetricCard(
                              icon: Icons.heart_broken_outlined,
                              color: AppColors.mortality,
                              tint: AppColors.mortalityTint,
                              label: 'Mortality',
                              value: formatNumber(totals.mortality),
                              caption:
                                  '${totals.mortalityPercent.toStringAsFixed(1)}% of birds placed',
                            ),
                          ),
                          Expanded(
                            child: MetricCard(
                              icon: Icons.grain,
                              color: AppColors.feed,
                              tint: AppColors.feedTint,
                              label: 'Feed used',
                              value: '${formatBags(totals.feedBags)} bags',
                              caption: '${formatNumber(totals.feedKg)} kg',
                            ),
                          ),
                        ],
                      ),
                                            Row(
                        spacing: 12,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: MetricCard(
                              icon: Icons.payments_outlined,
                              color: AppColors.money,
                              tint: AppColors.moneyTint,
                              label: 'Total costs',
                              value: formatMoney(totals.totalCost),
                              caption: 'chicks + other costs',
                            ),
                          ),
                          Expanded(
                            child: MetricCard(
                              icon: Icons.calculate_outlined,
                              color: AppColors.primary,
                              tint: AppColors.greenTint,
                              label: 'Cost per live bird',
                              value: totals.liveBirds > 0
                                  ? formatMoney(totals.costPerLiveBird)
                                  : '-',
                              caption: 'so far',
                            ),
                          ),
                        ],
                      ),

                                            Row(
                        spacing: 12,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: MetricCard(
                              icon: Icons.sell_outlined,
                              color: AppColors.primary,
                              tint: AppColors.greenTint,
                              label: 'Sales income',
                              value: formatMoney(totals.revenue),
                              caption:
                                  '${formatNumber(totals.sold)} birds sold',
                            ),
                          ),
                          Expanded(
                            child: MetricCard(
                              icon: totals.profit >= 0
                                  ? Icons.trending_up
                                  : Icons.trending_down,
                              color: totals.profit >= 0
                                  ? AppColors.primary
                                  : AppColors.redText,
                              tint: totals.profit >= 0
                                  ? AppColors.greenTint
                                  : AppColors.redTint,
                              label: 'Profit / loss',
                               valueColor: totals.profit >= 0
                                ? AppColors.primary
                                : AppColors.redText,
                              value:
                                  '${totals.profit < 0 ? '-' : '+'}${formatMoney(totals.profit.abs())}',
                              caption: 'income minus costs so far',
                            ),
                          ),
                        ],
                      ),

                      if (totals.liveBirds > 0)
                        _EstimateCard(
                          totals: totals,
                          expectedPrice: settings.expectedPrice,
                          onPriceChanged: settings.setExpectedPrice,
                        ),
                      _HarvestCard(summaries: shown),
                    ],
                  ],
                ),
              ),
      ),
    );
  }
}

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({required this.totals, required this.batchCount});

  final FlockTotals totals;
  final int batchCount;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primaryDark, AppColors.primary],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.25),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.mint,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'FLOCK LIVE OVERVIEW',
                  style: text.labelSmall?.copyWith(
                    color: Colors.white,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  batchCount == 1 ? '1 active batch' : '$batchCount active batches',
                  style: text.labelSmall?.copyWith(color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Divider(color: Colors.white.withValues(alpha: 0.2), height: 1),
          const SizedBox(height: 16),
          IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: _OverviewStat(
                    label: 'Live birds',
                    value: formatNumber(totals.liveBirds),
                    caption: 'of ${formatNumber(totals.placed)} placed',
                  ),
                ),
                VerticalDivider(
                  color: Colors.white.withValues(alpha: 0.2),
                  width: 1,
                ),
                Expanded(
                  child: _OverviewStat(
                    label: 'Mortality',
                    value: '${totals.mortalityPercent.toStringAsFixed(1)}%',
                    caption: '${formatNumber(totals.mortality)} birds',
                    valueColor: AppColors.mint,
                  ),
                ),
                VerticalDivider(
                  color: Colors.white.withValues(alpha: 0.2),
                  width: 1,
                ),
                Expanded(
                  child: _OverviewStat(
                    label: 'Livability',
                    value: '${totals.livabilityPercent.toStringAsFixed(1)}%',
                    caption: 'survival rate',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OverviewStat extends StatelessWidget {
  const _OverviewStat({
    required this.label,
    required this.value,
    required this.caption,
    this.valueColor = Colors.white,
  });

  final String label;
  final String value;
  final String caption;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: text.bodySmall?.copyWith(color: Colors.white70)),
        const SizedBox(height: 4),
        Text(value, style: text.headlineMedium?.copyWith(color: valueColor)),
        const SizedBox(height: 2),
        Text(
          caption,
          style: text.bodySmall?.copyWith(color: Colors.white60, fontSize: 11),
        ),
      ],
    );
  }
}

class _HarvestCard extends StatelessWidget {
  const _HarvestCard({required this.summaries});

  final List<BatchSummary> summaries;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    // The batch that is closest to harvest day.
    final next = ([...summaries]..sort(
            (a, b) => a.batch.daysToHarvest.compareTo(b.batch.daysToHarvest)))
        .first;
    final batch = next.batch;
    final left = batch.daysToHarvest;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: AppColors.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.amberTint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.event_available_outlined,
              color: AppColors.amberDark,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'NEXT HARVEST',
                  style: text.labelSmall?.copyWith(
                    color: AppColors.mutedText,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${batch.name} · Day ${batch.ageInDays} of ${Batch.cycleDays}',
                  style: text.titleMedium,
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: batch.cycleProgress,
                    minHeight: 8,
                    backgroundColor: AppColors.chipBackground,
                    color: AppColors.amber,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Column(
            children: [
              Text(left == 0 ? 'Now' : '$left', style: text.headlineMedium),
              Text(
                left == 0
                    ? 'harvest day'
                    : left == 1
                        ? 'day to go'
                        : 'days to go',
                style: text.bodySmall?.copyWith(fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyHome extends StatelessWidget {
  const _EmptyHome();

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
              Icons.egg_alt_outlined,
              size: 36,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 16),
          Text('No active batches', style: text.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Add a batch to see your flock overview here.',
            style: text.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const AddBatchScreen()),
            ),
            child: const Text('Add a batch'),
          ),
        ],
      ),
    );
  }
}

/// Estimated profit if every bird still alive were sold at one price, plus
/// the break-even price. The price you type here is saved.
class _EstimateCard extends StatefulWidget {
  const _EstimateCard({
    required this.totals,
    required this.expectedPrice,
    required this.onPriceChanged,
  });

  final FlockTotals totals;

  /// The selling price saved in settings (null if you have not set one).
  final double? expectedPrice;

  final ValueChanged<double?> onPriceChanged;

  @override
  State<_EstimateCard> createState() => _EstimateCardState();
}

class _EstimateCardState extends State<_EstimateCard> {
  late final TextEditingController _price;

  /// 90.0 -> "90", 93.333 -> "93.33"
  String _plain(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  @override
  void initState() {
    super.initState();
    final saved = widget.expectedPrice;
    _price = TextEditingController(text: saved == null ? '' : _plain(saved));
  }

  @override
  void didUpdateWidget(_EstimateCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The saved price finished loading, or was changed somewhere else.
    final typed = parseDecimal(_price.text);
    final saved = widget.expectedPrice;
    if (saved != oldWidget.expectedPrice && saved != typed) {
      _price.text = saved == null ? '' : _plain(saved);
    }
  }

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    final price = parseDecimal(value);
    widget.onPriceChanged(price != null && price > 0 ? price : null);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final totals = widget.totals;
    final average = totals.averageSalePrice;
    final typed = parseDecimal(_price.text);
    final usingTyped = typed != null && typed > 0;
    final price = usingTyped ? typed : average;
    final estimate = price == null ? null : totals.estimatedProfitAt(price);
    final breakEven = totals.breakEvenPricePerBird;

    final inProfit = (estimate ?? 0) >= 0;
    final color = estimate == null
        ? AppColors.mutedText
        : (inProfit ? AppColors.primary : AppColors.redText);
    final tint = estimate == null
        ? AppColors.chipBackground
        : (inProfit ? AppColors.greenTint : AppColors.redTint);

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
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  estimate == null
                      ? Icons.lightbulb_outline
                      : (inProfit ? Icons.trending_up : Icons.trending_down),
                  color: color,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      inProfit
                          ? 'ESTIMATED PROFIT IF ALL SOLD'
                          : 'ESTIMATED LOSS IF ALL SOLD',
                      style: text.labelSmall?.copyWith(
                        color: AppColors.mutedText,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      estimate == null
                          ? '-'
                          : '${inProfit ? '+' : '-'}'
                              '${formatMoney(estimate.abs())}',
                      style: AppTheme.statMetric.copyWith(color: color),
                    ),
                    Text(
                      price == null
                          ? 'Type your selling price below to see it'
                          : '${formatNumber(totals.liveBirds)} birds left at '
                              '${formatMoney(price)} each'
                              '${usingTyped ? '' : ' (your average so far)'}',
                      style: text.bodySmall?.copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _price,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: decimalInputFormatters,
            onChanged: _onChanged,
            decoration: InputDecoration(
              labelText: 'Selling price per bird (ZMW)',
              hintText: average == null ? 'e.g. 90' : _plain(average),
              helperText: 'Saved. You can change it any time.',
            ),
          ),
          if (average != null && usingTyped)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () {
                  _price.clear();
                  widget.onPriceChanged(null);
                },
                icon: const Icon(Icons.history, size: 18),
                label: Text(
                  'Use my average sale price (${formatMoney(average)})',
                ),
              ),
            ),
          if (breakEven != null) ...[
            const Divider(height: 28),
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.amberTint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.flag_outlined,
                    color: AppColors.amberDark,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'BREAK-EVEN PRICE',
                        style: text.labelSmall?.copyWith(
                          color: AppColors.mutedText,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        formatMoney(breakEven),
                        style: AppTheme.statMetric,
                      ),
                      Text(
                        breakEven == 0
                            ? 'Your costs are already covered'
                            : 'per remaining bird to cover all your costs',
                        style: text.bodySmall?.copyWith(fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}