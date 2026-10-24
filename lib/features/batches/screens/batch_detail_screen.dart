import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/batch.dart';
import '../../../data/models/batch_summary.dart';
import '../../../data/models/expense.dart';
import '../../../data/models/mortality_record.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/pill_chip.dart';
import '../../vaccination/screens/vaccination_screen.dart';
import '../providers/batch_detail_provider.dart';
import '../providers/batch_provider.dart';
import '../widgets/batch_card.dart';
import '../../more/providers/settings_provider.dart';
import '../../schedule/screens/care_schedule_screen.dart';

class BatchDetailScreen extends StatelessWidget {
  const BatchDetailScreen({super.key, required this.batchId});

  final int batchId;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => BatchDetailProvider(
        batchId: batchId,
        onChanged: () {
          if (context.mounted) context.read<BatchProvider>().load();
        },
      ),
      child: _BatchDetailView(batchId: batchId),
    );
  }
}

/// The kinds of records you can look at and delete.
enum _Section {
  mortality('Mortality'),
  feed('Feed'),
  weights('Weights'),
  costs('Costs'),
  sales('Sales');

  const _Section(this.label);

  final String label;
}

class _BatchDetailView extends StatefulWidget {
  const _BatchDetailView({required this.batchId});

  final int batchId;

  @override
  State<_BatchDetailView> createState() => _BatchDetailViewState();
}

class _BatchDetailViewState extends State<_BatchDetailView> {
  _Section _section = _Section.mortality;

  Future<void> _deleteRecord(
    Future<void> Function(BatchDetailProvider) delete,
  ) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete this record?',
      message: 'This cannot be undone.',
      action: 'Delete',
    );
    if (!ok || !mounted) return;
    await delete(context.read<BatchDetailProvider>());
  }

  Future<void> _toggleClosed(Batch batch) async {
    final closing = batch.isActive;
    final ok = await showConfirmDialog(
      context,
      title: closing ? 'Close ${batch.name}?' : 'Reopen ${batch.name}?',
      message: closing
          ? 'Use this when the flock has been harvested or sold. '
              'You can reopen it later.'
          : 'The batch will go back to your active list.',
      action: closing ? 'Close batch' : 'Reopen',
      destructive: false,
    );
    if (!ok || !mounted) return;

    final provider = context.read<BatchProvider>();
    if (closing) {
      await provider.closeBatch(batch);
    } else {
      await provider.reopenBatch(batch);
    }
  }

  Future<void> _deleteBatch(Batch batch) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete ${batch.name}?',
      message: 'All of its records will be deleted too. '
          'This cannot be undone.',
      action: 'Delete',
    );
    if (!ok || !mounted) return;

    await context.read<BatchProvider>().deleteBatch(batch.id!);
    if (mounted) Navigator.of(context).pop();
  }

  String _subtitle(DateTime date, String? extra) =>
      extra == null ? formatDate(date) : '${formatDate(date)} · $extra';

  String _capitalize(String s) => s[0].toUpperCase() + s.substring(1);

  IconData _categoryIcon(ExpenseCategory c) => switch (c) {
        ExpenseCategory.feed => Icons.grain,
        ExpenseCategory.medication => Icons.medication_outlined,
        ExpenseCategory.labour => Icons.people_outline,
        ExpenseCategory.power => Icons.bolt,
        ExpenseCategory.transport => Icons.local_shipping_outlined,
        ExpenseCategory.bedding => Icons.bed_outlined,
        ExpenseCategory.other => Icons.receipt_long_outlined,
      };

  int _count(BatchDetailProvider d, _Section s) => switch (s) {
        _Section.mortality => d.mortality.length,
        _Section.feed => d.feed.length,
        _Section.weights => d.weights.length,
        _Section.costs => d.expenses.length,
        _Section.sales => d.sales.length,
      };

  Widget _recordList(BatchDetailProvider detail) {
    if (detail.loading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: CircularProgressIndicator(),
        ),
      );
    }

    switch (_section) {
      case _Section.mortality:
        if (detail.mortality.isEmpty) {
          return const _EmptyNote('No mortality recorded yet.');
        }
        return Column(
          spacing: 8,
          children: [
            for (final r in detail.mortality)
              _RecordTile(
                icon: Icons.heart_broken_outlined,
                color: AppColors.mortality,
                tint: AppColors.mortalityTint,
                title: '${r.count} ${r.count == 1 ? 'bird' : 'birds'} · '
                    '${r.kind == MortalityRecord.cull ? 'Culled' : 'Died'}',
                subtitle: _subtitle(r.date, r.cause),
                onDelete: () => _deleteRecord((d) => d.deleteMortality(r)),
              ),
          ],
        );

      case _Section.feed:
        if (detail.feed.isEmpty) {
          return const _EmptyNote('No feed logged yet.');
        }
        return Column(
          spacing: 8,
          children: [
            for (final r in detail.feed)
              _RecordTile(
                icon: Icons.grain,
                color: AppColors.feed,
                tint: AppColors.feedTint,
                title:
                    '${formatBags(r.bags)} ${r.bags == 1 ? 'bag' : 'bags'} · '
                    '${_capitalize(r.feedType)}',
                subtitle: _subtitle(r.date, r.notes),
                onDelete: () => _deleteRecord((d) => d.deleteFeed(r)),
              ),
          ],
        );

        case _Section.weights:
        if (detail.weights.isEmpty) {
          return const _EmptyNote('No weigh-ins recorded yet.');
        }
        return Column(
          spacing: 8,
          children: [
            for (final w in detail.weights)
              _RecordTile(
                icon: Icons.scale_outlined,
                color: AppColors.slateText,
                tint: AppColors.chipBackground,
                title: '${formatWeight(w.averageKg)} average',
                subtitle: _subtitle(
                  w.date,
                  '${formatNumber(w.birdsWeighed)} birds · '
                  '${formatWeight(w.totalWeightKg)} total',
                ),
                onDelete: () => _deleteRecord((d) => d.deleteWeight(w)),
              ),
          ],
        );
      case _Section.costs:
        if (detail.expenses.isEmpty) {
          return const _EmptyNote('No costs added yet.');
        }
        return Column(
          spacing: 8,
          children: [
            for (final e in detail.expenses)
              _RecordTile(
                icon: _categoryIcon(e.category),
                color: AppColors.money,
                tint: AppColors.moneyTint,
                title: '${formatMoney(e.amount)} · ${e.category.label}',
                subtitle: _subtitle(e.date, e.description),
                onDelete: () => _deleteRecord((d) => d.deleteExpense(e)),
              ),
          ],
        );

      case _Section.sales:
        if (detail.sales.isEmpty) {
          return const _EmptyNote('No sales recorded yet.');
        }
        return Column(
          spacing: 8,
          children: [
            for (final s in detail.sales)
              _RecordTile(
                icon: Icons.sell_outlined,
                color: AppColors.primary,
                tint: AppColors.greenTint,
                title: '${formatNumber(s.birdsSold)} '
                    '${s.birdsSold == 1 ? 'bird' : 'birds'} · '
                    '${formatMoney(s.totalAmount)}',
                subtitle: _subtitle(
                  s.date,
                  '${formatMoney(s.pricePerBird)} per bird'
                  '${s.buyer == null ? '' : ' · ${s.buyer}'}',
                ),
                onDelete: () => _deleteRecord((d) => d.deleteSale(s)),
              ),
          ],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final batches = context.watch<BatchProvider>();
    final detail = context.watch<BatchDetailProvider>();
    final summary =
        batches.all.where((s) => s.batch.id == widget.batchId).firstOrNull;

    // The batch was just deleted: this screen is about to close.
    if (summary == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final batch = summary.batch;

    return Scaffold(
      appBar: AppBar(title: Text(batch.name)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            spacing: 16,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              BatchCard(summary: summary),
              _MoneyCard(summary: summary),
              Text('Records', style: text.titleMedium),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  spacing: 8,
                  children: [
                    for (final s in _Section.values)
                      PillChip(
                        label: '${s.label} ${_count(detail, s)}',
                        selected: _section == s,
                        onTap: () => setState(() => _section = s),
                      ),
                  ],
                ),
              ),
              _recordList(detail),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => VaccinationScreen(batchId: batch.id),
                  ),
                ),
                icon: const Icon(Icons.vaccines_outlined),
                label: const Text('Vaccination schedule'),
              ),
                           OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => CareScheduleScreen(batchId: batch.id!),
                  ),
                ),
                icon: const Icon(Icons.checklist_rounded),
                label: const Text('Daily plan'),
              ),
              const SizedBox(height: 8),
              Text('Manage batch', style: text.titleMedium),
              OutlinedButton.icon(
                onPressed: () => _toggleClosed(batch),
                icon: Icon(batch.isActive ? Icons.flag_outlined : Icons.replay),
                label: Text(batch.isActive ? 'Close batch' : 'Reopen batch'),
              ),
              TextButton.icon(
                onPressed: () => _deleteBatch(batch),
                style: TextButton.styleFrom(foregroundColor: AppColors.redText),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Delete batch'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Income, costs and profit for one batch, plus an estimate of the profit
/// if all the birds that are left were sold at one price.
class _MoneyCard extends StatefulWidget {
  const _MoneyCard({required this.summary});

  final BatchSummary summary;

  @override
  State<_MoneyCard> createState() => _MoneyCardState();
}

class _MoneyCardState extends State<_MoneyCard> {
  late final TextEditingController _price;

  /// 90.0 -> "90", 93.333 -> "93.33"
  String _plain(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  @override
  void initState() {
    super.initState();
    // Start from the price you saved on Home, or the average you were paid.
    final saved = context.read<SettingsProvider>().expectedPrice;
    final start = saved ?? widget.summary.averageSalePrice;
    _price = TextEditingController(
      text: start == null ? '' : _plain(start),
    );
  }

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final summary = widget.summary;
    final profit = summary.profit;
    final inProfit = profit >= 0;
    final live = summary.liveBirds;
    final average = summary.averageSalePrice;
    final price = parseDecimal(_price.text);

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
          Text(
            'MONEY',
            style: text.labelSmall?.copyWith(
              color: AppColors.mutedText,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 12),
          _MoneyRow(label: 'Sales income', value: formatMoney(summary.revenue)),
          _MoneyRow(
            label: 'Chicks',
            value: formatMoney(summary.batch.chickCost),
          ),
          _MoneyRow(
            label: 'Other costs',
            value: formatMoney(summary.expenses),
          ),
          const Divider(height: 24),
          Row(
            children: [
              Expanded(
                child: Text(
                  inProfit ? 'Profit' : 'Loss',
                  style: text.titleMedium,
                ),
              ),
              Text(
                '${inProfit ? '+' : '-'}${formatMoney(profit.abs())}',
                style: text.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: inProfit ? AppColors.primary : AppColors.redText,
                ),
              ),
            ],
          ),
          if (live > 0) ...[
            const Divider(height: 24),
            Text(
              'IF ALL THE BIRDS LEFT ARE SOLD',
              style: text.labelSmall?.copyWith(
                color: AppColors.mutedText,
                letterSpacing: 0.8,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _price,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: decimalInputFormatters,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: 'Selling price per bird (ZMW)',
                helperText: '${formatNumber(live)} birds still alive',
              ),
            ),
            if (average != null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => setState(() => _price.text = _plain(average)),
                  icon: const Icon(Icons.history, size: 18),
                  label: Text(
                    'Use my average sale price (${formatMoney(average)})',
                  ),
                ),
              ),
              if (summary.breakEvenPricePerBird != null)
              _MoneyRow(
                label: 'Break-even price per bird',
                value: formatMoney(summary.breakEvenPricePerBird!),
              ),
            const SizedBox(height: 8),
            if (price == null || price <= 0)
              Text('Enter a price to see the estimate.', style: text.bodySmall)
            else ...[
              _MoneyRow(
                label: 'Income from ${formatNumber(live)} birds',
                value: formatMoney(live * price),
              ),
              _MoneyRow(
                label: 'Estimated total income',
                value: formatMoney(summary.revenue + live * price),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      summary.estimatedProfitAt(price) >= 0
                          ? 'Estimated profit'
                          : 'Estimated loss',
                      style: text.titleMedium,
                    ),
                  ),
                  Text(
                    '${summary.estimatedProfitAt(price) >= 0 ? '+' : '-'}'
                    '${formatMoney(summary.estimatedProfitAt(price).abs())}',
                    style: text.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: summary.estimatedProfitAt(price) >= 0
                          ? AppColors.primary
                          : AppColors.redText,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _MoneyRow extends StatelessWidget {
  const _MoneyRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label, style: text.bodyMedium)),
          Text(
            value,
            style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _RecordTile extends StatelessWidget {
  const _RecordTile({
    required this.icon,
    required this.color,
    required this.tint,
    required this.title,
    required this.subtitle,
    required this.onDelete,
  });

  final IconData icon;
  final Color color;
  final Color tint;
  final String title;
  final String subtitle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: text.titleMedium),
                Text(
                  subtitle,
                  style: text.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onDelete,
            tooltip: 'Delete',
            icon: const Icon(
              Icons.delete_outline,
              color: AppColors.mutedText,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyNote extends StatelessWidget {
  const _EmptyNote(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: Text(message, style: Theme.of(context).textTheme.bodySmall),
      ),
    );
  }
}